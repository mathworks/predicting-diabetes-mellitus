function [U,coverage] = glucoseTimeline(X,E)
% Times are minutes relative to ICU admission. Every value must be available by day one.
U = X;
use = E.Minute>=-1440 & (E.Minute>=0 | E.Minute>=E.HospitalStart) & ...
    E.Minute<=1440 & E.Revised<=1440 & isfinite(E.Revised) & ...
    isfinite(E.Glucose) & E.Glucose>0;
E = E(use,:);
assert(all(ismember(E.Encounter,1:height(X))),"Invalid encounter index")
% Collapse simultaneous draws so a duplicated timestamp cannot add a time point.
[pairs,~,idx] = unique([E.Encounter E.Minute],"rows");
g = accumarray(idx,E.Glucose,[],@median);
r = pairs(:,1);
t = pairs(:,2);
n = height(X);
pre = accumarray(r(t<0),1,[n 1]);
day = accumarray(r(t>=0),1,[n 1]);
coverage = table(sum(pre),sum(day),nnz(day),nnz(pre+day),nnz(day==0 & pre>0), ...
    VariableNames=["PriorTimes","DayTimes","DayPatients","AnyPatients","Recovered"]);
U.glucose_prior = accumarray(r(t<0),g(t<0),[n 1],@median,NaN);
U.glucose_early = accumarray(r(t>=0 & t<360),g(t>=0 & t<360),[n 1],@median,NaN);
U.glucose_late = accumarray(r(t>=360),g(t>=360),[n 1],@median,NaN);
U.glucose_median = accumarray(r,g,[n 1],@median,NaN);
U.glucose_span_hours = accumarray(r,t,[n 1],@max,NaN)/60 - accumarray(r,t,[n 1],@min,NaN)/60;
U.glucose_change = nan(n,1);
if ~isempty(r)
    first = [1;find(diff(r))+1];
    last = [first(2:end)-1;numel(r)];
    U.glucose_change(r(first)) = g(last)-g(first);
    U.glucose_change(pre+day<2) = NaN;
end
end
