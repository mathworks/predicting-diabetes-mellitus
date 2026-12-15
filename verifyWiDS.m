function results = verifyWiDS
% Replay each held-out prediction and score the independent unlabeled table.
out = "runs/wids/";
M = load(out+"model.mat");
R = load(out+"reviewModel.mat");
A = load(out+"reviewTest.mat");
D = load(out+"evaluation.mat");
file = "data/TrainingWiDS2021.csv";
[X,y,site] = loadICU(file);
assert(height(X)==130157 && isequal(D.y,y) && isequal(D.site,site))
assert(size(unique([site D.fold],"rows"),1)==numel(unique(site)))
for k = 1:5
    use = D.fold==k;
    replay = predictWiDS(R.model(k),X(use,:));
    assert(max(abs(replay.score-D.P(use,end)))<1e-12)
    assert(isequal(~replay.hasGlucose,A.missing(use)))
    subset = use & A.missing;
    for tier=1:3
        col = [6 7 2];
        expected = A.P(subset,1)>=A.C(subset,col(tier));
        assert(isequal(str2double(extractBefore(replay.reviewTier(~replay.hasGlucose)," -"))<=tier,expected))
    end
    for variant = ["ensemble","model"]
        col = width(D.P)-(variant=="ensemble");
        [p,flag] = predictICU(M.(variant)(k),X(use,:));
        assert(max(abs(p-D.P(use,col)))<1e-12 && isequal(flag,D.flags(use,col)))
    end
end
hasGlucose = hasWiDSGlucose(X);
cuts = [M.model.threshold];
cut = reshape(cuts(D.fold),[],1);
groups = [hasGlucose ~hasGlucose];
audit = cell(2,1);
for i = 1:2
    use = groups(:,i);
    audit{i} = [table(i==1,nnz(use),VariableNames=["GlucoseAvailable","Encounters"]) scoreICU(y(use),D.P(use,end),cut(use))];
end
writetable(vertcat(audit{:}),out+"glucose_audit.csv")
unlabeled = "data/UnlabeledWiDS2021.csv";
[U,target] = loadICU(unlabeled);
assert(isempty(target) && isequal(U.Properties.VariableNames,X.Properties.VariableNames))
encounter_id = readIDs(unlabeled);
assert(height(U)==10234 && numel(unique(encounter_id))==height(U))
assert(isempty(intersect(encounter_id,readIDs(file))))
report = predictWiDS(R.model,U);
assert(isequal(report.score,predictICU(M.model,U)))
assert(~any(report.reviewTier=="Unranked"))
assert(isequal(report,predictWiDS(R.model,U(:,end:-1:1))))
diabetes_mellitus = report.score;
assert(all(report.decision(~report.hasGlucose)=="Review - missing glucose"))
writetable([table(encounter_id) report],out+"review.csv")
assert(all(isfinite(diabetes_mellitus) & diabetes_mellitus>=0 & diabetes_mellitus<=1))
assert(max(abs(diabetes_mellitus(1:20)-predictICU(M.model,U(1:20,end:-1:1))))<1e-12)
writetable(table(encounter_id,diabetes_mellitus),out+"predictions.csv")
saved = readtable(out+"predictions.csv");
assert(isequal(saved.encounter_id,encounter_id) && max(abs(saved.diabetes_mellitus-diabetes_mellitus))<1e-12)
results = readtable(out+"results.csv",TextType="string");
for j = 1:width(D.P)
    s = scoreICU(y,D.P(:,j),0.5);
    assert(abs(s.AUROC-results.AUROC(j))<1e-12)
end
fprintf("Verified %d labeled and %d unlabeled encounters, %d hospitals, %d predictors\n",height(X),height(U),numel(unique(site)),width(X))
end

function id = readIDs(file)
opts = detectImportOptions(file);
opts.SelectedVariableNames = "encounter_id";
T = readtable(file,opts);
id = T.encounter_id;
assert(all(isfinite(id)))
end
