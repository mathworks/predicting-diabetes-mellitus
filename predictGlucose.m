function result = predictGlucose(model,X,events)
% X contains day-one summaries. Encounter indexes rows of X, starting at one.
U = glucoseTimeline(X,events);
available = isfinite(U.glucose_median);
score = nan(height(X),1);
decision = repmat("Insufficient glucose data",height(X),1);
if any(available)
    [p,flag] = predictICU(model,U(available,:));
    score(available) = p;
    decision(available) = "Below cutoff";
    ix = find(available);
    decision(ix(flag)) = "Flagged";
end
result = table(score,decision);
end
