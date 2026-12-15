function plotProgress
% Compare all 15 networks on the epochs every network completed.
M = load("runs/eicu/model.mat");
D = load("runs/eicu/evaluation.mat");
validation = M.history(:,M.modes=="context");
training = M.trainLoss(:,M.modes=="context");
n = min(cellfun(@numel,validation),[],"all");
loss = zeros(n,2,numel(validation));
best = zeros(numel(validation),1);
for i = 1:numel(validation)
    [~,best(i)] = min(validation{i});
    loss(:,:,i) = [training{i}(1:n) validation{i}(1:n)];
end
curve = mean(loss,3);
disp([min(best) median(best) max(best)])
disp(curve)
writetable(table((1:n)',curve(:,1),curve(:,2),VariableNames=["Epoch","Training","Validation"]),"evidence/loss.csv")
p = D.P(:,D.labels=="Ensemble");
flag = D.flags(:,D.labels=="Ensemble");
y = logical(D.y);
assert(all(isfinite(p) & p>=0 & p<=1))
s = scoreICU(y,p,0.5);
teal = [0.01 .46 .44];
rust = [.78 .28 .09];
navy = [.11 .21 .34];
fig = figure(Visible="off",Theme="light",Color="white",Position=[40 40 1230 540]);
t = tiledlayout(fig,1,2,Padding="loose",TileSpacing="loose");
title(t,"Diabetes prediction on day one in intensive care",FontSize=20,Color=navy)
subtitle(t,sprintf("PhysioNet eICU Demo    /    %s patients    /    5 hospital folds    /    %.3f AUROC", ...
    string(numel(y)),s.AUROC),FontSize=13)
nexttile
a = plot(1:n,curve,"-o",LineWidth=2.5,MarkerSize=4);
a(1).Color = teal;
a(2).Color = rust;
xlim([1 n])
xticks(1:2:n)
xlabel("Training epoch")
ylabel("Average log loss  (lower is better)")
title("Training and validation loss",Color=navy)
subtitle(sprintf("First %d epochs shared by all %d networks",n,numel(validation)))
legend("Training","Validation",Location="northeast",Box="off")
grid on
box off
nexttile
edges = 0:0.05:1;
counts = [histcounts(p(~y),edges)' histcounts(p(y),edges)'];
assert(sum(counts,"all")==numel(y))
b = bar(edges(1:end-1)+0.025,counts,1,"stacked",EdgeColor="white");
b(1).FaceColor = navy;
b(2).FaceColor = teal;
xlim([0 1])
xlabel("Model score on unseen hospitals")
ylabel("Patients per score interval")
title("Where the predictions overlap",Color=navy)
subtitle(sprintf("%d detected   /   %d missed   /   %d false alarms", ...
    nnz(flag & y),nnz(~flag & y),nnz(flag & ~y)))
legend("No diabetes flag","Recorded diabetes",Location="northeast",Box="off")
box off
set(findall(fig,Type="axes"),FontSize=12)
exportgraphics(fig,"progress.png",Resolution=160,BackgroundColor="white",Padding=24)
close(fig)
end
