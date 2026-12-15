function review = fitReview(model,X,y,fold,k)
% No held-out records enter preprocessing, fitting, selection or thresholds.
missing = ~hasWiDSGlucose(X);
validation = fold==mod(k,5)+1;
train = fold~=k & ~validation;
v = validation & missing;
t = y(v);
assert(any(t==1) && any(t==0))
review.ridge = fitMissing(X(train & missing,:),y(train & missing));
[Z,review.transform] = encodeICU(X(train,:),"noGlucose");
V = encodeICU(X(v,:),[],review.transform);
review.net = fitNet(Z,y(train),V,t,[32 16],100*k);
scores = reviewScores(model,review,X(v,:));
auc = zeros(1,width(scores));
for j = 1:width(scores)
    a = scoreICU(t,scores(:,j),0.5);
    auc(j) = a.AUROC;
end
[~,review.choice] = max(auc);
review.validationAUC = auc;
positive = sort(scores(t==1,:),1,"descend");
review.cut = positive(ceil(0.8*height(positive)),:);
ranked = sort(scores(:,1),"descend");
review.reviewCuts = [ranked(ceil(numel(ranked)*0.10)) ranked(ceil(numel(ranked)*0.25)) review.cut(1)];
assert(all(diff(review.reviewCuts)<=0),"The sensitivity cutoff conflicts with the review budgets.")
end
