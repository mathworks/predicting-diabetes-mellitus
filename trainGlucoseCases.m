function results = trainGlucoseCases
% Hospital-held-out specialists for glucose-observed cases, stratified by peak.
out = "runs/wids/";
D = load(out+"evaluation.mat");
M = load(out+"model.mat","model");
[X,y,site] = loadICU("data/TrainingWiDS2021.csv");
assert(isequal(y,D.y) && isequal(site,D.site))
has = hasWiDSGlucose(X);
peak = X.d1_glucose_max;
peak(~isfinite(peak)) = X.glucose_apache(~isfinite(peak));
use = has & isfinite(peak);
assert(nnz(use)>10000)
labels = ["Low glucose specialist","Middle glucose specialist","High glucose specialist"];
P = nan(height(X),4);
C = nan(height(X),4);
B = nan(height(X),1);
G = nan(height(X),1);
for k=1:5
    test = D.fold==k;
    val = D.fold==mod(k,5)+1;
    train = ~test & ~val;
    knots = quantile(peak(train & has),[.33 .67]);
    band = discretize(peak,[-Inf knots Inf]);
    basev = predictICU(M.model(k),X(val,:));
    baset = predictICU(M.model(k),X(test,:));
    pv = basev; pt = baset;
    pval = repmat(basev,1,3); ptest = repmat(baset,1,3);
    thresholds = nan(1,3);
    for j=1:3
        tr = train & has & band==j;
        va = val & has & band==j;
        te = test & has & band==j;
        if nnz(tr)<500 || nnz(va)<100 || nnz(te)<100, continue; end
        [Z,s] = encodeICU(X(tr,:),"context");
        V = encodeICU(X(va,:),[],s);
        net = fitNet(Z,y(tr),V,y(va),[32 16],700*k+j);
        pval(va,j) = netScore(net,encodeICU(X(va,:),[],s));
        ptest(te,j) = netScore(net,encodeICU(X(te,:),[],s));
        pos = sort(pval(va & band==j,j),"descend");
        thresholds(j)=pos(ceil(.8*numel(pos)));
    end
    P(test,1)=baset;
    B(test)=baset;
    G(test)=band(test);
    C(test,1)=M.model(k).threshold;
    for j=1:3
        te = test & has & band==j;
        P(te,j+1)=ptest(te,j);
        C(te,j+1)=thresholds(j);
    end
    fprintf("Fold %d specialists trained.\n",k)
end
rows=cell(4,1);
names=["Original ensemble";labels'];
for j=1:4
    if j==1, ok=use; else, ok=use & G==j-1 & isfinite(P(:,j)); end
    a=scoreICU(y(ok),P(ok,j),C(ok,j));
    ci=pairedAUC(y(ok),P(ok,j),B(ok),site(ok));
    rows{j}=[table(names(j),nnz(ok),VariableNames=["Method","N"]) a table(ci(1),ci(2),VariableNames=["DeltaLow","DeltaHigh"])];
end
results=vertcat(rows{:});
disp(results)
writetable(results,out+"glucose_cases.csv")
end
