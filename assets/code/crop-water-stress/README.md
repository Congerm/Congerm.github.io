# Potato Field CWSI Prediction Model

## Description

A spatial linear model (`splm`) that predicts CWSI everywhere in the field, including locations without a monitor.

We use the five field covariates plus a squared NDVI term and 40 spatial features:

`CWSI ~ SLOPE + TWI + ASPECT + ECA_SHALLOW + NDVI + NDVI2 + SF1-40`

The spatial features SF1-SF40 are weights of the distance to 40 centers spread over the field by `fields::cover.design`, with tau set by the class rule of thumb. An exponential spatial covariance on `POINT_X`, `POINT_Y` captures the correlation left over after the mean structure, so predictions use both the covariates and nearby observed values.

Leave-one-out cross-validation on the 1943 monitored locations gives 
RMSPE = 0.345 (a plain `lm` on the covariates alone gives 0.435 so there is meaningful improvement).

## Dependencies

`spmodel`, `ggplot2`

## Object(s)

`cwsi_model.rds` holds a single object `cwsi_model` (a `list`), so we could use rds instead of RData. It has:

- `cwsi_model$model` - the fitted `splm` model
- `cwsi_model$field` - `data.frame` of all field locations with the
  covariates and spatial features already computed, to simplify the prediction
- `cwsi_model$centers` - 40 x 2 `matrix` of the spatial feature centers
- `cwsi_model$tau` - `numeric` scale for the Gaussian weights
- `cwsi_model$K` - `numeric`, number of spatial features (40)

## Usage

```r
library(spmodel)
library(ggplot2)

cwsi_model <- readRDS("cwsi_model.rds")
field <- cwsi_model$field

# Used local = TRUE because its faster and gives almost the same predictions
field$CWSI_pred <- predict(cwsi_model$model, newdata = field, local = TRUE)

ggplot(field, aes(x = POINT_X, y = POINT_Y, color = CWSI_pred)) +
  geom_point() +
  scale_color_viridis_c() +
  labs(color = "CWSI") +
  coord_equal()
```

## Output

`predict()` returns a numeric vector of predicted CWSI values, one for each field location. 

The ggplot call draws a color map of predicted water stress across the field.
