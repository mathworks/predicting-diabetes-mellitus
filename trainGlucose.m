function model = trainGlucose
% Matched comparison against the original day-one ensemble.
if ~isfile("runs/eicu/evaluation.mat"), trainICU; end
D = load("runs/eicu/evaluation.mat");
[X,y,site,E] = loadICU;
assert(isequal(y,D.y) && isequal(site,D.site))
[U,coverage] = glucoseTimeline(X,E);
disp(coverage)
ok = isfinite(U.glucose_median);
baseline = D.P(:,D.labels=="Ensemble");
previous = load("runs/eicu/model.mat","ensemble");
thresholds = [previous.ensemble.threshold];
oldCut = reshape(thresholds(D.fold),[],1);
assert(isequal(baseline>=oldCut,D.flags(:,D.labels=="Ensemble")))
p = nan(size(y));
cut = p;
model = repmat(struct("nets",[],"transforms",[],"threshold",0),1,5);
loss = cell(5,3);
training = cell(5,3);
for k = 1:5
    test = D.fold==k;
    val = D.fold==mod(k,5)+1;
    train = ~test & ~val;
    [Z,s] = encodeICU(U(train,:),"context");
    V = encodeICU(U(val,:),[],s);
    model(k).transforms = {s,s,s};
    for j = 1:3
        [model(k).nets{j},loss{k,j},training{k,j}] = fitNet(Z,y(train),V,y(val),[32 16],100*k+j-1);
    end
    model(k).threshold = 0.5;
    v = predictICU(model(k),U(val,:));
    pos = sort(v(y(val)==1),"descend");
    model(k).threshold = pos(ceil(0.8*numel(pos)));
    p(test) = predictICU(model(k),U(test,:));
    cut(test) = model(k).threshold;
end
assert(all(isfinite(p)))
a = scoreICU(y,baseline,oldCut);
b = scoreICU(y,p,cut);
c = scoreICU(y(ok),p(ok),cut(ok));
d = scoreICU(y(ok),baseline(ok),oldCut(ok));
results = [table(["Original";"Timeline";"OriginalCovered";"TimelineCovered"],VariableNames="Method") [a;b;d;c]];
disp(results)
interval = pairedAUC(y,p,baseline,site);
disp(interval)
disp([nnz(~ok) sum(y(~ok))])
if ~isfolder("evidence"), mkdir evidence; end
writetable(results,"evidence/timeline.csv")
writetable(coverage,"evidence/coverage.csv")
save("runs/eicu/timeline.mat","p","cut","ok","loss","training","interval")
save("GlucoseModel.mat","model")
end
