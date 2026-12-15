function interval = pairedAUC(y,p,baseline,group)
% Paired percentile interval for AUROC(p) minus AUROC(baseline).
y = double(y(:));
assert(all([numel(p),numel(baseline),numel(group)]==numel(y)))
assert(all(isfinite([p(:); baseline(:); group(:)])) && all(y==0 | y==1))
[groups,~,g] = unique(group(:));
n = numel(groups);
[~,~,a] = unique(-p(:));
[~,~,b] = unique(-baseline(:));
stream = RandStream('mt19937ar','Seed',2021);
delta = nan(500,1);
for k = 1:numel(delta)
    counts = accumarray(randi(stream,n,n,1),1,[n 1]);
    w = counts(g);
    pos = w.*y;
    neg = w-pos;
    pairs = sum(pos)*sum(neg);
    if pairs>0
        delta(k) = (wins(a,pos,neg)-wins(b,pos,neg))/pairs;
    end
end
valid = sort(delta(isfinite(delta)));
if isempty(valid)
    interval = [NaN NaN];
else
    interval = reshape(valid(ceil([0.025 0.975]*numel(valid))),1,2);
end
end

function count = wins(bin,pos,neg)
positive = accumarray(bin,pos);
negative = accumarray(bin,neg);
count = sum(negative.*(cumsum(positive)-0.5*positive));
end
