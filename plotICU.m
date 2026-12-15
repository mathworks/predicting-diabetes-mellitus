function plotICU
% Regenerate the presentation from aggregate and out-of-fold results.
r = readtable("runs/eicu/results.csv",TextType="string");
d = load("runs/eicu/evaluation.mat");
fig = figure(Theme="light",Color="white",Position=[50 50 1240 540],Visible="off");
layout = tiledlayout(fig,1,2,Padding="loose",TileSpacing="loose");
title(layout,"Day one in the ICU   |   Can the model generalize across hospitals?",FontSize=16)
subtitle(layout,"PhysioNet eICU Demo    /    Five hospital folds    /    One held-out prediction per person",FontSize=12)
nexttile
order = [3 1 6 2 4 5 7];
b = barh(r.AUROC(order),0.62,EdgeColor="none",FaceColor="flat",BaseValue=0.5);
b.CData = repmat([0.30 0.43 0.55],7,1);
b.CData(end,:) = [0 0.52 0.45];
yticks(1:7)
yticklabels(["No glucose","Basic logistic","Routine labs","Full logistic","Raw network","Context network","Ensemble"])
xlim([0.5 0.89])
text(r.AUROC(order)+0.008,1:7,compose("%.3f",r.AUROC(order)))
xlabel("AUROC   (chance = 0.5)")
title("What changes the ranking?")
box off
nexttile
hold on
plot([0 1],[0 1],"--",Color=[.6 .6 .6])
for j = [1 2 7]
    [~,~,ix] = unique(-d.P(:,j));
    tp = cumsum(accumarray(ix,d.y));
    fp = cumsum(accumarray(ix,1-d.y));
    plot([0;fp/fp(end)],[0;tp/tp(end)],LineWidth=2)
end
scatter(1-r.Specificity(7),r.Sensitivity(7),60,"k","filled")
legend("Chance","Basic logistic","Full logistic","Ensemble","Validation cutoffs",Location="southeast",Box="off")
xlabel("False positive rate")
ylabel("Sensitivity")
title("How many false alarms?")
exportgraphics(fig,"eicu.png",Resolution=140,BackgroundColor="white")
close(fig)
end
