function verifyGlucose
M = load("GlucoseModel.mat");
D = load("runs/eicu/evaluation.mat");
A = load("runs/eicu/timeline.mat");
[X,y,site,E] = loadICU;
assert(isequal(y,D.y) && isequal(site,D.site))
[U,c] = glucoseTimeline(X,E);
assert(c.AnyPatients==nnz(A.ok) && c.Recovered==c.AnyPatients-c.DayPatients)
assert(isequaln(U,glucoseTimeline(X,flipud(E))))
late = E.Minute>1440 | E.Revised>1440 | E.Minute< -1440 | ...
    (E.Minute<0 & E.Minute<E.HospitalStart);
assert(any(late) && isequaln(U,glucoseTimeline(X,E(~late,:))))
for k = 1:5
    use = D.fold==k;
    [keep,index] = ismember(E.Encounter,find(use));
    events = E(keep,:);
    events.Encounter = index(keep);
    R = predictGlucose(M.model(k),X(use,:),events);
    ok = A.ok(use);
    assert(all(isnan(R.score(~ok))) && all(R.decision(~ok)=="Insufficient glucose data"))
    assert(max(abs(R.score(ok)-A.p(use & A.ok)))<1e-12)
    assert(isequal(R.decision(ok)=="Flagged",A.p(use & A.ok)>=A.cut(use & A.ok)))
end
R = predictGlucose(M.model,X,E);
assert(all(isfinite(R.score(A.ok))) && all(isnan(R.score(~A.ok))))
% Boundary checks use a single row and controlled offsets only for testing.
test = array2table([1 -1441 0 1 -2000;1 -10 -5 2 -9;1 0 0 90 -9; ...
    1 0 0 110 -9;1 360 360 140 -9;1 1440 1440 180 -9;1 1440 1441 999 -9], ...
    VariableNames=E.Properties.VariableNames);
u = glucoseTimeline(X(1,:),test);
assert(isnan(u.glucose_prior) && u.glucose_early==100 && u.glucose_late==160)
assert(u.glucose_span_hours==24 && u.glucose_change==80)
r = predictGlucose(M.model,X(1,:),E([],:));
assert(isnan(r.score))
disp("Timestamp and model replay checks passed")
end
