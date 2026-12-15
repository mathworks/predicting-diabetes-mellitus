function model = fitMissing(X,y)
% Ridge logistic regression for encounters without a glucose measurement.
assert(isequal(size(y),[height(X) 1]) && isequal(unique(double(y)),[0;1]))
[Z,transform] = encodeICU(X,"noGlucose");
A = [Z ones(height(X),1)];
penalty = 40*eye(size(A,2));
penalty(end,end) = 0;
beta = zeros(size(A,2),1);
beta(end) = log(sum(y)/sum(1-y));
for k = 1:30
    p = 1./(1+exp(-A*beta));
    gradient = A'*(p-y) + penalty*beta;
    H = A'*(A.*(p.*(1-p))) + penalty;
    step = H\gradient;
    % Limit the change in log odds on rare predictor combinations.
    beta = beta - step/max(1,norm(A*step,Inf)/2);
    if norm(step,Inf)<1e-8, break; end
end
model.transform = transform;
model.beta = beta;
end
