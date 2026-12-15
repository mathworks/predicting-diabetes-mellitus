function scores = reviewScores(model,review,X)
base = predictICU(model,X);
ridge = scoreMissing(review.ridge,X);
transfer = netScore(review.net,encodeICU(X,[],review.transform));
scores = [base ridge transfer];
end
