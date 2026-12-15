function report = predictWiDS(model,X)
% Preserve the ensemble score. Tiers only order review of incomplete records.
[score,flag] = predictICU(model,X);
hasGlucose = hasWiDSGlucose(X);
decision = repmat("Below cutoff",height(X),1);
decision(flag) = "Flagged";
decision(~hasGlucose) = "Review - missing glucose";
reviewTier = repmat("Not applicable",height(X),1);
reviewTier(~hasGlucose) = "Unranked";
if isfield(model,"reviewCuts") && any(~hasGlucose)
    cuts = mean(vertcat(model.reviewCuts),1);
    assert(all(isfinite(cuts)) && all(diff(cuts)<=0))
    level = sum(score(~hasGlucose)>=cuts,2);
    tiers = ["4 - Standard";"3 - Expanded";"2 - Elevated";"1 - Highest"];
    reviewTier(~hasGlucose) = tiers(level+1);
end
report = table(score,hasGlucose,decision,reviewTier);
end
