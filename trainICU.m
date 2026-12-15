function [model,results] = trainICU(file)
% Five hospital folds. Each outer test fold is scored exactly once.
if nargin
    [X,y,site] = loadICU(file);
    tag = "wids";
else
    [X,y,site] = loadICU();
    tag = "eicu";
end
assert(all(ismember(y,[0 1])) && all(isfinite(site)) && ~isempty(y))
[groups,~,id] = unique(site);
stream = RandStream('mt19937ar','Seed',2026);
assignment = mod(randperm(stream,numel(groups))-1,5)+1;
fold = reshape(assignment(id),[],1);
out = fullfile("runs",tag);
if ~isfolder(out), mkdir(out); end
labels = ["BasicLogit","FullLogit","NoGlucoseMLP","RawMLP","ContextMLP","RoutineMLP","Ensemble","Selected"];
modes = ["basic","raw","noGlucose","raw","context","context","context","routine"];
widths = {[],[],[32 16],[32 16],[32 16],[32 16],[32 16],[32 16]};
P = nan(height(X),numel(labels));
cutoffs = nan(size(P));
rows = cell(numel(labels),5);
ensemble = repmat(struct("nets",[],"transforms",[],"threshold",0),1,5);
model = ensemble;
nets = cell(size(modes));
prep = nets;
history = cell(5,numel(modes));
trainLoss = cell(size(history));
for k = 1:5
    test = fold==k;
    val = fold==mod(k,5)+1;
    train = ~test & ~val;
    assert(all([numel(unique(y(train))) numel(unique(y(val))) numel(unique(y(test)))]==2))
    v = zeros(nnz(val),numel(modes));
    q = zeros(nnz(test),numel(modes));
    for j = 1:numel(modes)
        [Z,prep{j}] = encodeICU(X(train,:),modes(j));
        V = encodeICU(X(val,:),[],prep{j});
        seed = 100*k + (j==6) + 2*(j==7);
        [nets{j},history{k,j},trainLoss{k,j}] = fitNet(Z,y(train),V,y(val),widths{j},seed);
        v(:,j) = netScore(nets{j},V);
        q(:,j) = netScore(nets{j},encodeICU(X(test,:),[],prep{j}));
    end
    members = {1,2,3,4,5,8,5:7};
    v = [v(:,[1:5 8]) mean(v(:,5:7),2)];
    q = [q(:,[1:5 8]) mean(q(:,5:7),2)];
    loss = -mean(y(val).*log(max(v,eps))+(1-y(val)).*log(max(1-v,eps)));
    candidates = [1 2 4 5 7];
    [~,idx] = min(loss(candidates));
    best = candidates(idx);
    v = v(:,[1:end best]);
    q = q(:,[1:end best]);
    P(test,:) = q;
    % Use the largest validation cutoff retaining at least 80% of positives.
    positive = sort(v(y(val)==1,:),1,'descend');
    cut = positive(ceil(0.8*height(positive)),:);
    cutoffs(test,:) = repmat(cut,nnz(test),1);
    ensemble(k).nets = nets(5:7);
    ensemble(k).transforms = prep(5:7);
    ensemble(k).threshold = cut(7);
    model(k).nets = nets(members{best});
    model(k).transforms = prep(members{best});
    model(k).threshold = cut(end);
    model(k).choice = labels(best);
    check = predictICU(model(k),X(test,:));
    assert(max(abs(check-q(:,end)))<1e-12)
    for j = 1:numel(labels)
        a = scoreICU(y(test),q(:,j),cut(j));
        rows{j,k} = [table(k,labels(j),nnz(train),nnz(val),nnz(test), ...
            labels(best),cut(j),VariableNames=["Fold","Method","Train","Validation","Test","Choice","Cutoff"]) a];
    end
    fprintf('Fold %d chose %s, test AUROC %.4f\n',k,labels(best),a.AUROC)
end
flags = P>=cutoffs;
details = vertcat(rows{:});
summaryRows = cell(size(labels));
for j = 1:numel(labels)
    a = scoreICU(y,P(:,j),cutoffs(:,j));
    ci = pairedAUC(y,P(:,j),P(:,2),site);
    summaryRows{j} = [table(labels(j),VariableNames="Method") a ...
        table(ci(1),ci(2),VariableNames=["DeltaLow","DeltaHigh"])];
end
results = vertcat(summaryRows{:});
disp(results)
writetable(results,fullfile(out,"results.csv"))
writetable(details,fullfile(out,"folds.csv"))
save(fullfile(out,"model.mat"),"model","ensemble","history","trainLoss","modes","tag")
save(fullfile(out,"evaluation.mat"),"P","flags","y","fold","site","labels")
end
