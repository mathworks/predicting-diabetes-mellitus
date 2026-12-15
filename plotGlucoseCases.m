function plotGlucoseCases
R=readtable("runs/wids/glucose_cases.csv",TextType="string");
fig=figure(Visible="off",Theme="light",Color="white",Position=[40 40 1100 460]);
t=tiledlayout(fig,1,2,Padding="loose",TileSpacing="loose");
title(t,"Hospital-held-out glucose specialists",FontSize=19)
subtitle(t,"Each specialist is scored only on its glucose range")
nexttile
bar([R.AUROC(2:4) R.AUROC(1)*ones(3,1)]',EdgeColor="none")
xticklabels(["Low peak","Middle peak","High peak"])
ylabel("AUROC")
legend("Specialist","Full ensemble overall",Location="southoutside",Orientation="horizontal",Box="off")
title("Ranking within each glucose group")
ylim([.5 .9]); grid on; box off
nexttile
bar([R.Sensitivity(2:4) R.Specificity(2:4)]',EdgeColor="none")
xticklabels(["Low peak","Middle peak","High peak"])
ylabel("Rate at validation cutoff")
legend("Sensitivity","Specificity",Location="southoutside",Orientation="horizontal",Box="off")
title("Case detection comes with false alarms")
ylim([0 1]); grid on; box off
exportgraphics(fig,"glucose-cases.png",Resolution=150,Padding=22)
close(fig)
end
