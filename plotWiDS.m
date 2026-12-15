function plotWiDS
out = "runs/wids/";
M = load(out+"model.mat");
D = load(out+"evaluation.mat");
R = readtable(out+"results.csv",TextType="string");
train = M.trainLoss(:,M.modes=="context");
val = M.history(:,M.modes=="context");
n = min(cellfun(@numel,val),[],"all");
curve = zeros(n,2,numel(val));
for k=1:numel(val)
    curve(:,:,k) = [train{k}(1:n) val{k}(1:n)];
end
curve = mean(curve,3);
writetable(table((1:n)',curve(:,1),curve(:,2),VariableNames=["Epoch","Train","Validation"]),out+"loss.csv")
fig = figure(Visible="off",Theme="light",Color="white",Position=[40 40 1240 530]);
t = tiledlayout(fig,1,2,Padding="loose",TileSpacing="loose");
title(t,"WiDS 2021    |    Predicting recorded diabetes in the ICU",FontSize=19)
subtitle(t,"130,157 encounters     /     204 hospital IDs     /     5 hospital holdouts",FontSize=13)
teal = [0 .45 .43];
orange = [.8 .3 .08];
nexttile
a = plot(1:n,curve,"-o",LineWidth=2.4,MarkerSize=4);
a(1).Color = teal;
a(2).Color = orange;
legend("Training","Validation",Box="off")
title("Learning progress")
subtitle("Mean loss over epochs shared by all 15 ensemble networks")
xlabel("Epoch")
ylabel("Log loss  (lower is better)")
xlim([1 n])
grid on
box off
nexttile
hold on
colors = [.46 .53 .6;orange;teal];
methods = ["BasicLogit","FullLogit","Selected"];
titles = ["Basic logistic","Full logistic","Validation choice"];
for j=1:3
    col = D.labels==methods(j);
    [~,~,ix] = unique(-D.P(:,col));
    tp = cumsum(accumarray(ix,D.y));
    fp = cumsum(accumarray(ix,1-D.y));
    plot([0;fp/fp(end)],[0;tp/tp(end)],LineWidth=2.3,Color=colors(j,:), ...
        DisplayName=titles(j)+"    "+compose("%.4f",R.AUROC(col)))
end
plot([0 1],[0 1],"--",Color=[.7 .7 .7],HandleVisibility="off")
scatter(1-R.Specificity(end),R.Sensitivity(end),55,"k","filled",DisplayName="Validation cutoffs")
legend(Location="southeast",Box="off")
title("Ranking on unseen hospitals")
subtitle("Pooled test AUROC for each method")
xlabel("False positive rate")
ylabel("Sensitivity")
grid on
set(findall(fig,Type="axes"),FontSize=12)
exportgraphics(fig,"wids.png",Resolution=150,Padding=24)
close(fig)
end
