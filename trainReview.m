function trainReview
out = "runs/wids/";
D = load(out+"evaluation.mat");
M = load(out+"model.mat","model");
[X,y,site] = loadICU("data/TrainingWiDS2021.csv");
assert(isequal(y,D.y) && isequal(site,D.site))
missing = ~hasWiDSGlucose(X);
names = ["Global";"GroupCutoff";"Ridge";"Transfer";"ValidationChoice";"Top10";"Top25"];
P = nan(height(X),numel(names));
C = P;
model = M.model;
for k=1:5
    r = fitReview(model(k),X,y,D.fold,k);
    test = D.fold==k & missing;
    scores = reviewScores(model(k),r,X(test,:));
    P(test,:) = scores(:,[1 1:3 r.choice 1 1]);
    C(test,:) = repmat([model(k).threshold r.cut r.cut(r.choice) r.reviewCuts(1:2)],nnz(test),1);
    model(k).reviewCuts = r.reviewCuts;
    disp([k r.validationAUC r.choice])
end
assert(max(abs(P(missing,1)-D.P(missing,end)))<1e-12)
rows = cell(size(names));
for j=1:numel(names)
    a = scoreICU(y(missing),P(missing,j),C(missing,j));
    ci = pairedAUC(y(missing),P(missing,j),P(missing,1),site(missing));
    rows{j} = [table(names(j),VariableNames="Method") a ...
        table(ci(1),ci(2),VariableNames=["DeltaLow","DeltaHigh"])];
end
results = vertcat(rows{:});
disp(results)
writetable(results,out+"review_methods.csv")
save(out+"reviewModel.mat","model")
save(out+"reviewTest.mat","P","C","missing","names")
end
