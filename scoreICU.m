function metrics = scoreICU(y,p,threshold)
% One row per encounter. A score equal to the threshold counts as positive.
y = double(y(:));
p = double(p(:));
assert(numel(y)==numel(p) && ~isempty(y) && all(y==0 | y==1))
assert(all(p>=0 & p<=1) && (isscalar(threshold) || isequal(size(threshold),size(y))) && all(isfinite(threshold)))

% Advance both curves once per distinct score so ties never depend on row order.
[~,~,bin] = unique(-p);
pos = accumarray(bin,y);
neg = accumarray(bin,1-y);
hits = cumsum(pos);
seen = cumsum(pos+neg);
AUROC = sum(neg.*(hits-0.5*pos))/(sum(pos)*sum(neg));
AP = sum(pos.*(hits./seen))/sum(pos);
Brier = mean((p-y).^2);
q = min(1-eps,max(eps,p));
LogLoss = -mean(y.*log(q)+(1-y).*log1p(-q));

flag = p>=threshold;
TP = nnz(flag & y==1);
FP = nnz(flag & y==0);
TN = nnz(~flag & y==0);
FN = nnz(~flag & y==1);
Sensitivity = TP/(TP+FN);
Specificity = TN/(TN+FP);
Precision = TP/(TP+FP);
Accuracy = (TP+TN)/numel(y);
metrics = table(AUROC,AP,Brier,LogLoss,Sensitivity,Specificity,Precision,Accuracy,TP,FP,TN,FN);
end
