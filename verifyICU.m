function verifyICU
% Exercise metrics, input contracts and the persisted out-of-fold predictions.
s = scoreICU([1;0],[0.4;0.4],0.4);
assert(s.AUROC==0.5 && s.AP==0.5 && s.FP==1 && s.TP==1)
s = scoreICU([0;1],[0;1],0.5);
assert(s.AUROC==1 && s.Brier==0 && s.AP==1)
[X,y,site] = loadICU;
D = load("runs/eicu/evaluation.mat");
M = load("runs/eicu/model.mat");
assert(isequal(D.y,y) && isequal(D.site,site))
assert(size(unique([site D.fold],"rows"),1)==numel(unique(site)))
for k = 1:5
    rows = D.fold==k;
    [p,f] = predictICU(M.model(k),X(rows,:));
    assert(max(abs(p-D.P(rows,end)))<1e-12 && isequal(f,D.flags(rows,end)))
    [p,f] = predictICU(M.ensemble(k),X(rows,:));
    assert(max(abs(p-D.P(rows,end-1)))<1e-12 && isequal(f,D.flags(rows,end-1)))
end
one = X(1,:);
one{:,:} = NaN;
expectError(@() predictICU(M.model,one),"ICU:Blank")
one.age = 60;
assert(isfinite(predictICU(M.model,one)))
one.age = Inf;
expectError(@() predictICU(M.model,one),"ICU:Invalid")
expectError(@() predictICU(M.model,X(:,2:end)),"ICU:Schema")
expectError(@() predictICU(M.model,X([],:)),"ICU:Empty")
one = X(1:10,end:-1:1);
one.diabetes_mellitus = 1-y(1:10);
assert(isequal(predictICU(M.model,one),predictICU(M.model,X(1:10,:))))
ci = pairedAUC(y,D.P(:,1),D.P(:,1),site);
assert(all(ci==0))

% Check the alternate schema with a local fixture, never used in training.
t = removevars(X(1:10,:),["female","d1_glucose_count","d1_bedside_glucose_min", ...
    "d1_bedside_glucose_max","d1_bedside_glucose_count"]);
t.gender = repmat("F",10,1);
t.h1_glucose_min = nan(10,1);
t.h1_glucose_max = t.h1_glucose_min;
path = string(tempname)+".csv";
writetable(t,path)
cleanup = onCleanup(@() delete(path));
[U,target] = loadICU(path);
assert(isempty(target) && all(U.female==1))
t.hospital_id = site(1:10);
t.encounter_id = (1:10)';
t.diabetes_mellitus = y(1:10);
t = renamevars(t,["d1_hgb_max","d1_hgb_min"],["d1_hemaglobin_max","d1_hemaglobin_min"]);
writetable(t,path)
[V,target] = loadICU(path);
assert(isequaln(U,V) && isequal(target,y(1:10)))
U.d1_glucose_max = (100:109)';
[Z,s] = encodeICU(U,"context");
assert(isequal(s.knots,[102 104 107 108]))
assert(isequal(Z,encodeICU(U,[],s)) && all(isfinite(Z),"all"))
assert(isequal(Z(1,:),encodeICU(U(1,:),[],s)))
disp("ICU checks passed")
end

function expectError(action,id)
try
    action();
catch err
    assert(string(err.identifier)==id,err.message)
    return
end
error("Expected rejection with %s",id)
end
