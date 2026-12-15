library(spmodel)
library(dplyr)

d <- read.csv("PotatoCWSI.csv")
obs <- subset(d, !is.na(CWSI))
locs <- as.matrix(obs[c("POINT_X", "POINT_Y")])

# 40 Gaussian-weight spatial features over cover.design centers (class method)
K <- 40
set.seed(469)
centers <- fields::cover.design(locs, nd = K)$design
tau <- 1.5 * max(apply(fields::rdist(centers), 1, function(x) sort(x)[2]))
SF <- exp(-fields::rdist(locs, centers)^2 / (2 * tau^2))
colnames(SF) <- paste0("SF", 1:K)

obs$NDVI2 <- obs$NDVI^2
dat <- bind_cols(obs, as.data.frame(SF))

# CWSI on every column except the coords (coords are the xcoord/ycoord args)
model <- splm(CWSI ~ . - POINT_X - POINT_Y,
              data = dat,
              xcoord = POINT_X, ycoord = POINT_Y,
              spcov_type = "exponential")

# ready-to-predict data for the whole field (features baked in)
field <- cbind(d,
               exp(-fields::rdist(as.matrix(d[c("POINT_X", "POINT_Y")]), centers)^2 / (2 * tau^2)) |>
                 `colnames<-`(paste0("SF", 1:K)))
field$NDVI2 <- field$NDVI^2

cwsi_model <- list(model = model, field = field, centers = centers, tau = tau, K = K)
saveRDS(cwsi_model, "cwsi_model.rds")

loocv(model)$RMSPE   # 0.3447
AIC(model)           # 1350.6
