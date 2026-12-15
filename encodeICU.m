function [Z,s] = encodeICU(X,mode,s)
% Fit statistics only when called without a saved transform.
if nargin<3
    s.names = string(X.Properties.VariableNames);
    s.mode = mode;
end
names = s.names;
A = X{:,names};
A(~isfinite(A)) = NaN;
switch s.mode
    case "routine"
        A = A(:,~contains(names,["bedside","count","h1_"]));
    case "noGlucose"
        A = A(:,~contains(names,"glucose"));
    case "basic"
        A = [X.age X.bmi X.d1_glucose_max];
    case "context"
        lo = X.d1_glucose_min;
        hi = X.d1_glucose_max;
        A = [A hi-lo (hi-lo)./max(hi,1) hi.*X.bmi];
        if ismember("h1_glucose_max",names)
            % WiDS supplies hour and day extrema, without individual timestamps.
            A = [A hi-X.h1_glucose_max X.h1_glucose_min-lo];
            if nargin<3
                observed = sort(hi(isfinite(hi)));
                assert(~isempty(observed),"Training fold has no glucose peaks")
                s.knots = observed(ceil(numel(observed)*[.25 .5 .75 .9]))';
            end
        elseif nargin<3
            s.knots = [100 140 180 240];
        end
        if ~isfield(s,"knots"), s.knots = [100 140 180 240]; end
        for x = [lo hi]
            A = [A max(x-s.knots,0)]; %#ok<AGROW>
        end
end
A(~isfinite(A)) = NaN;
missing = isnan(A);
if nargin<3
    s.center = median(A,1,"omitnan");
    s.center(isnan(s.center)) = 0;
end
A = A-s.center;
A(missing) = 0;
if nargin<3
    s.scale = std(A,0,1);
    s.scale(s.scale<1e-8) = 1;
end
Z = [max(-5,min(5,A./s.scale)) double(missing)];
end
