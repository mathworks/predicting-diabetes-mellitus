function [p, activation, gates] = netScore(net, X, drop)
% Rows are encounters. Only training passes a nonzero dropout rate.
if nargin < 3, drop = 0; end
depth = numel(net);
activation = cell(1,depth);
gates = cell(1,depth-1);
for k = 1:depth
    activation{k} = [X ones(size(X,1),1)];
    z = activation{k} * net{k};
    if k < depth
        gates{k} = double(z > 0);
        if drop > 0
            gates{k} = gates{k} .* (rand(size(z)) >= drop) / (1-drop);
        end
        X = z .* gates{k};
    end
end
p = 1 ./ (1 + exp(-z));
end
