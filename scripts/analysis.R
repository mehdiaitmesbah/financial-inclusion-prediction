# Mehdi Aït-Mesbah | Projet individuel de Master 2, Université Paris Cité
# Depuis la racine du projet, lancer source("scripts/analysis.R")
library(rpart)
library(randomForest)
dir.create("resultats", showWarnings = FALSE)
save_csv <- function(d, name) write.csv(d, file.path("resultats", paste0(name, ".csv")), row.names = FALSE)
vars <- c("account_mob","age","female","educ","inc_q","emp_in","con1",
          "urbanicity","account_fin","internet_use")
read_sample <- function(code, file) {
  csv <- file.path("data", paste0(code, ".csv"))
  if (file.exists(csv)) d <- read.csv(csv) else {
    d <- as.data.frame(haven::read_dta(file.path("data", file)))
  }
  d <- as.data.frame(lapply(d[vars], as.numeric))
  stopifnot(!anyNA(d[setdiff(vars, "educ")]), all(d$account_mob %in% 0:1))
  d$account_mob <- factor(d$account_mob, levels = 0:1)
  d
}
a <- read_sample("A", "Sample_1_Groupe_1.dta")
b <- read_sample("B", "Sample_2.dta")
# Tirage stratifié, même partition pour toutes les méthodes
set.seed(123)
idx <- unlist(lapply(split(seq_len(nrow(a)), a$account_mob),
                     function(i) sample(i, round(0.7 * length(i)))))
sets <- list(A_train = a[idx, ], A_test = a[-idx, ], B_test = b)
save_csv(do.call(rbind, lapply(names(sets), function(key) {
  d <- sets[[key]]
  data.frame(sample = key, n = nrow(d), positives = sum(d$account_mob == "1"),
             missing_educ = sum(is.na(d$educ)))
})), "echantillons")
mode_educ <- as.numeric(names(which.max(table(sets$A_train$educ))))
sets <- lapply(sets, function(d) {
  d$educ[is.na(d$educ)] <- mode_educ
  d
})
train <- sets$A_train
logit <- glm(account_mob ~ ., data = train, family = binomial())
# Élagage selon la règle d'une erreur standard
set.seed(123)
full <- rpart(account_mob ~ ., train, method = "class", parms = list(split="information"),
              control = rpart.control(cp=0, xval=10))
tab <- full$cptable
best <- which.min(tab[,"xerror"])
row <- which(tab[,"xerror"] <= tab[best,"xerror"] + tab[best,"xstd"])[1]
tree <- prune(full, cp=tab[row,"CP"])
save_csv(as.data.frame(tab), "elagage")
set.seed(123)
bag <- randomForest(account_mob ~ ., train, ntree=100, mtry=9)
set.seed(123)
forest <- randomForest(account_mob ~ ., train, ntree=500, mtry=3)

# AdaBoost binaire discret, arbres de profondeur 2
sign_class <- function(y) ifelse(y == "1", 1, -1)
boost <- function(d, rounds=500) {
  y <- sign_class(d$account_mob)
  w <- rep(1/nrow(d), nrow(d))
  ensemble <- list()
  for (i in seq_len(rounds)) {
    fit <- rpart(account_mob ~ ., data=d, weights=w, method="class",
                 control=rpart.control(maxdepth=2, cp=0, xval=0))
    wrong <- sign_class(predict(fit, d, type="class")) != y
    err <- sum(w[wrong])
    if (err >= 0.5) break
    alpha <- 0.5 * log((1-err)/max(err, 1e-12))
    ensemble[[i]] <- list(tree=fit, alpha=alpha)
    if (err == 0) break
    w <- w * exp(ifelse(wrong, alpha, -alpha))
    w <- w/sum(w)
  }
  stopifnot(length(ensemble)>0)
  ensemble
}
ada <- boost(train)
score <- function(d) {
  x <- d[-1]
  margin <- Reduce("+", lapply(ada, function(m)
    m$alpha * sign_class(predict(m$tree, x, type="class"))))
  cbind(Logit=predict(logit,x,type="response"),
        CART=predict(tree,x,type="prob")[,"1"],
        Bagging=predict(bag,x,type="prob")[,"1"],
        RandomForest=predict(forest,x,type="prob")[,"1"],
        AdaBoost=margin)
}
# AUC par les rangs moyens, y compris en présence d'ex aequo
metrics <- function(y, s, cut) {
  pos <- y == "1"
  pred <- s >= cut
  tp <- sum(pos & pred)
  fp <- sum(!pos & pred)
  tn <- sum(!pos & !pred)
  fn <- sum(pos & !pred)
  n <- sum(pos)
  auc <- (sum(rank(s)[pos])-n*(n+1)/2)/(n*sum(!pos))
  data.frame(accuracy=mean(pos==pred), auc=auc,
             precision=if(tp+fp>0) tp/(tp+fp) else NA_real_,
             recall=tp/n, specificity=tn/(tn+fp), f1=2*tp/(2*tp+fp+fn),
             TP=tp, FP=fp, TN=tn, FN=fn)
}
results <- do.call(rbind, lapply(c("A_test","B_test"), function(key) {
  d <- sets[[key]]
  scores <- score(d)
  do.call(rbind,lapply(colnames(scores),function(m)
    data.frame(sample=key, model=m, metrics(d$account_mob, scores[,m], if(m=="AdaBoost") 0 else 0.5))))
}))
save_csv(results, "performances")
print(results)
writeLines(c(paste("educ =",mode_educ),paste("AdaBoost rounds =",length(ada)),
             capture.output(sessionInfo())), "resultats/session.txt")

# Comparaison des deux tests sur une même échelle
draw <- function() {
  par(mfrow=c(1,2), mar=c(4,7.6,3.6,1), oma=c(3,0,3,0), family="sans")
  blue <- "#15547A"
  orange <- "#BC481C"
  for (metric in c("accuracy","auc")) {
    a1 <- results[results$sample=="A_test",]
    b1 <- results[results$sample=="B_test",]
    u <- a1[[metric]]
    v <- b1[[metric]]
    y <- 5:1
    plot(NA,xlim=c(.40,.87),ylim=c(.5,5.5),axes=FALSE,xlab="",ylab="",
         main=if(metric=="auc") "AUC-ROC" else "Taux de bonnes prédictions")
    ticks <- (5:8)/10
    abline(v=ticks,col="#E0E6EB")
    axis(1,at=ticks,labels=format(ticks,decimal.mark=","),tick=FALSE)
    axis(2,at=y,labels=c("Logit","CART","Bagging","Random Forest","AdaBoost"),las=1,tick=FALSE)
    abline(v=if(metric=="auc") .5 else mean(b$account_mob=="0"),lty=2,col="#687583")
    segments(v,y,u,y,lwd=3,col="#BDCAD4")
    points(u,y,pch=16,col=blue,cex=1.4)
    points(v,y,pch=17,col=orange,cex=1.4)
    text(u,y,formatC(u,format="f",digits=3,decimal.mark=","),pos=4,col=blue,cex=.85)
    text(v,y,formatC(v,format="f",digits=3,decimal.mark=","),pos=2,col=orange,cex=.85)
  }
  mtext("Pays A  (points, 600 personnes)                  Pays B  (triangles, 1 000 personnes)",side=3,outer=TRUE,font=2)
  mtext("Pointillés : classe majoritaire du pays B (0,667) à gauche et classement aléatoire (0,5) à droite.",side=1,outer=TRUE,cex=.88)
}
png("resultats/comparaison.png",width=1800,height=720,res=138,type="cairo")
draw()
invisible(dev.off())
pdf("resultats/comparaison.pdf",width=13,height=5.2)
draw()
invisible(dev.off())
