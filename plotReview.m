function plotReview
r = readtable("runs/wids/review_methods.csv",TextType="string");
[found,ix] = ismember(["Global","Top10","Top25","GroupCutoff"],r.Method);
assert(all(found))
r = r(ix,:);
fig = figure(Visible="off",Theme="light",Color="white",Position=[40 40 1100 490]);
t = tiledlayout(fig,1,2,Padding="loose",TileSpacing="loose");
title(t,"When all five glucose fields are missing",FontSize=19)
subtitle(t,"WiDS 2021   /   7,652 encounters   /   464 recorded positives   /   5 hospital holdouts",FontSize=13)
for k=1:2
    nexttile
    if k==1
        values = r.TP;
        color = [0 .45 .43];
        heading = "Positives prioritized";
        limit = 464;
    else
        values = r.FP;
        color = [.74 .33 .12];
        heading = "Negatives also prioritized";
        limit = 4500;
    end
    barh(values,0.6,FaceColor=color,EdgeColor="none")
    xlim([0 limit])
    yticks(1:4)
    yticklabels(["Global cutoff","Highest","Top two tiers","Top three tiers"])
    set(gca,YDir="reverse",FontSize=12)
    text(values+limit*.02,1:4,string(values),FontSize=12)
    title(heading)
    xlabel("Encounters")
    box off
end
exportgraphics(fig,"review.png",Resolution=150,Padding=22)
close(fig)
end
