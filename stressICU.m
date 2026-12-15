function results = stressICU
% Simulate unavailable tests at inference without retraining or moving cutoffs.
[X,y,site] = loadICU;
M = load("runs/eicu/model.mat");
D = load("runs/eicu/evaluation.mat");
assert(isequal(site,D.site) && isequal(y,D.y))
names = string(X.Properties.VariableNames);
scenarios = ["Original","NoBedside","NoGlucose","NoLabs"];
remove = {false(size(names)),contains(names,"bedside"),contains(names,"glucose"),startsWith(names,"d1_")};
rows = cell(4,1);
for j = 1:numel(remove)
    U = X;
    if j>1
        cols = names(remove{j});
        U{:,cols} = nan(height(X),numel(cols));
        % No recorded tests means zero observed measurements.
        counts = cols(endsWith(cols,"_count"));
        U{:,counts} = zeros(height(X),numel(counts));
    end
    p = nan(size(y));
    cutoff = nan(size(y));
    for k = 1:5
        ix = D.fold==k;
        p(ix) = predictICU(M.ensemble(k),U(ix,:));
        cutoff(ix) = M.ensemble(k).threshold;
    end
    if j==1
        assert(max(abs(p-D.P(:,D.labels=="Ensemble")))<1e-12)
    end
    rows{j} = [table(scenarios(j),VariableNames="Scenario") scoreICU(y,p,cutoff)];
end
results = vertcat(rows{:});
disp(results)
writetable(results,"evidence/stress.csv")
end
