function [net, history, trainLoss] = fitNet(X, y, V, t, widths, seed)
% Train a binary classifier on standardized rows. Empty widths gives logistic regression.
n = size(X,1);
assert(isequal(size(y),[n 1]) && isequal(size(t),[size(V,1) 1]))
assert(all(ismember([y;t],[0 1])) && ~isempty(t) && n > 0)
state = rng(seed,'twister');
restore = onCleanup(@() rng(state));
dims = [size(X,2) widths(:)' 1];
depth = numel(dims)-1;
W = cell(1,depth);
for k = 1:depth
    W{k} = [randn(dims(k),dims(k+1))*sqrt(2/dims(k)); zeros(1,dims(k+1))];
end
W{end} = 0.1 * W{end};
W{end}(end) = log((sum(y)+1)/(n-sum(y)+1));
m = cellfun(@(w) zeros(size(w)),W,'UniformOutput',false);
v = m;
grad = m;
batch = min(512,max(64,ceil(n/24)));
epochs = min(100,max(25,ceil(2500*batch/n)));
history = zeros(epochs,1);
trainLoss = zeros(epochs,1);
peak = 0.003;
if depth == 1, peak = 0.01; end
step = 0;
best = Inf;
for epoch = 1:epochs
    order = randperm(n);
    lr = peak * (0.55 + 0.45*cos(pi*(epoch-1)/(epochs-1)));
    for first = 1:batch:n
        idx = order(first:min(n,first+batch-1));
        [p,a,gates] = netScore(W,X(idx,:),0.2);
        delta = (p-y(idx))/numel(idx);
        norm2 = 0;
        for k = depth:-1:1
            grad{k} = a{k}' * delta;
            norm2 = norm2 + sum(grad{k}.^2,'all');
            if k > 1
                delta = (delta * W{k}(1:end-1,:)') .* gates{k-1};
            end
        end
        step = step + 1;
        scale = max(1,sqrt(norm2)/2);
        for k = 1:depth
            g = grad{k}/scale;
            m{k} = 0.9*m{k} + 0.1*g;
            v{k} = 0.999*v{k} + 0.001*g.^2;
            update = (m{k}/(1-0.9^step)) ./ (sqrt(v{k}/(1-0.999^step))+1e-8);
            % AdamW excludes the last row, which holds biases.
            W{k}(1:end-1,:) = (1-lr*0.01) * W{k}(1:end-1,:);
            W{k} = W{k} - lr*update;
        end
    end
    if nargout>2
        u = min(1-1e-12,max(1e-12,netScore(W,X)));
        trainLoss(epoch) = -mean(y.*log(u)+(1-y).*log1p(-u));
        assert(isfinite(trainLoss(epoch)))
    end
    q = min(1-1e-12,max(1e-12,netScore(W,V)));
    history(epoch) = -mean(t.*log(q) + (1-t).*log1p(-q));
    assert(isfinite(history(epoch)),'Nonfinite validation loss')
    if history(epoch) < best
        best = history(epoch);
        bestEpoch = epoch;
        net = W;
    elseif epoch-bestEpoch >= 10
        break
    end
end
history = history(1:epoch);
trainLoss = trainLoss(1:epoch);
end
