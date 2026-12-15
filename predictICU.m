function [p,flag] = predictICU(model,X)
% Predict on a named table using the validation-selected model from each fold.
assert(~isempty(model) && istable(X) && height(X)>0,"ICU:Empty","Provide a model and at least one row.")
names = model(1).transforms{1}.names;
assert(all(ismember(names,X.Properties.VariableNames)),"ICU:Schema","Required columns are missing.")
values = X{:,names};
assert(isnumeric(values) && isreal(values) && ~any(isinf(values),"all"),"ICU:Invalid","Use numeric inputs and NaN for missing values.")
assert(all(any(isfinite(values),2)),"ICU:Blank","A row has no usable predictors.")
scores = zeros(height(X),numel(model));
for k = 1:numel(model)
    f = model(k);
    for j = 1:numel(f.nets)
        Z = encodeICU(X,[],f.transforms{j});
        scores(:,k) = scores(:,k)+netScore(f.nets{j},Z)/numel(f.nets);
    end
end
p = mean(scores,2);
flag = p>=mean([model.threshold]);
end
