function plotGlucose
A = load("runs/eicu/timeline.mat");
D = load("runs/eicu/evaluation.mat");
n = min(cellfun(@numel,A.loss),[],"all");
L = zeros(n,2,numel(A.loss));
for k=1:numel(A.loss)
    L(:,:,k) = [A.training{k}(1:n) A.loss{k}(1:n)];
end
fig = figure(Visible="off",Theme="light",Color="white",Position=[40 40 1180 510]);
t = tiledlayout(fig,1,2,Padding="loose",TileSpacing="loose");
title(t,"Glucose readings before and after ICU admission",FontSize=20)
subtitle(t,sprintf("eICU Demo    /    %d patients with glucose data    /    %d without readings    /    5 hospital folds",nnz(A.ok),nnz(~A.ok)),FontSize=13)
nexttile
a = plot(1:n,mean(L,3),"-o",LineWidth=2.5,MarkerSize=4);
a(1).Color = [0 .45 .43];
a(2).Color = [.78 .28 .09];
legend("Training","Validation",Box="off")
xlim([1 n])
title("Learning progress")
subtitle("Mean across 15 networks through their last shared epoch")
xlabel("Epoch")
ylabel("Log loss  (lower is better)")
grid on
box off
nexttile
y = D.y(A.ok);
scores = [D.P(A.ok,D.labels=="Ensemble") A.p(A.ok)];
hold on
colors = [.4 .46 .55;0 .45 .43];
names = ["Previous","With timestamps"];
for j=1:2
    [~,~,ix] = unique(-scores(:,j));
    hits = cumsum(accumarray(ix,y));
    alarms = cumsum(accumarray(ix,1-y));
    s = scoreICU(y,scores(:,j),0.5);
    plot([0;alarms/alarms(end)],[0;hits/hits(end)],LineWidth=2,Color=colors(j,:), ...
        DisplayName=names(j)+"   "+compose("%.3f",s.AUROC))
end
plot([0 1],[0 1],"--",Color=[.7 .7 .7],HandleVisibility="off")
legend(Location="southeast",Box="off")
title("Performance on unseen hospitals")
subtitle("AUROC on the same patients with available glucose")
xlabel("False positive rate")
ylabel("Sensitivity")
grid on
set(findall(fig,Type="axes"),FontSize=12)
exportgraphics(fig,"glucose.png",Resolution=150,Padding=22)
close(fig)
end
