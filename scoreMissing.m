function p = scoreMissing(model,X)
Z = encodeICU(X,[],model.transform);
logit = Z*model.beta(1:end-1) + model.beta(end);
p = 1./(1+exp(-logit));
end
