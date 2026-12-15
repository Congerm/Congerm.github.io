
# Project Report: Predicting Yellow-Flag Counts With Random Forests

**Team:** Matthew Conger, Bekah Jensen  
**Route:** C: build a dataset  
**Repository:** [README](README.md)

## Why we chose this project

Our project attempts to predict the number of yellow flags associated with a Formula 1 event. We chose this project because we both have a strong interest in Formula 1 racing and wanted to explore whether race conditions could be used to predict safety-related incidents.

In Formula 1, yellow flags are warning signals that alert drivers to hazards on the track and require them to slow down and proceed with caution. If we could predict the number of warning events based on factors such as location, weather conditions, track type, or track length, teams could potentially prepare for higher-risk races more effectively.

The ultimate goal is driver safety. While predicting yellow-flag counts may seem like a small problem, understanding which events are more likely to experience incidents could help teams and organizers take additional precautions. Even small improvements in preparation could make a meaningful difference over the course of a racing season.

## What we planned and what we did

**1. Obtain Data From Open F1**

The first thing we did was get data from the Open F1 site. They collect data on races and allow users to pull data from the site using an API. The API is open to the public and requires no key. From the site, we obtained session data, which includes unique session IDs and location information for each event, weather data for each event, and yellow-flag occurrences. Track length and track type were scraped from Wikipedia.

**2. Clean and Combine Data**

After the data was pulled, we summed all the yellow-flag data for each unique session ID, calculated the average weather attributes for each unique session, and then combined all these into a singular dataset. Track type and track length were appended to the final set.

The pipeline to recreate the data can be found in the following Jupyter notebook, [Data Reproduction](Reproduce_data.ipynb). Run the notebook from top to bottom to recreate the data.

The first five rows of the dataset are below (excluding redundant location data):

| Session Type | Circuit | Year | Rainfall | Air Temp. | Humidity | Wind Speed | Pressure | Track Temp. | Wind Direction | Yellow Flags | Lap Length (km) | Laps | Total Track Length (km) | Track Type |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Practice | Sakhir | 2023 | 0.0 | 26.83 | 21.86 | 2.11 | 1009.66 | 35.97 | 205.50 | 9 | 5.412 | 57 | 308.484 | Race |
| Practice | Sakhir | 2023 | 0.0 | 26.84 | 26.08 | 2.09 | 1009.91 | 36.44 | 215.83 | 2 | 5.412 | 57 | 308.484 | Race |
| Practice | Sakhir | 2023 | 0.0 | 26.64 | 42.82 | 1.15 | 1013.12 | 36.38 | 242.64 | 0 | 5.412 | 57 | 308.484 | Race |
| Practice | Sakhir | 2023 | 0.0 | 26.99 | 12.26 | 2.58 | 1017.31 | 40.48 | 300.10 | 2 | 5.412 | 57 | 308.484 | Race |

**3. Exploratory Data Analysis**

After gathering and cleaning the data, we did an exploratory data analysis to get an idea of what the data looks like.

A histogram of the yellow-flag data shows that many observations in the data have a yellow-flag count of 0. 200 out of the 640 observations in the dataset have 0 yellow-flag occurrences.

![Histogram](./Images/yellow_flag_histogram.png)

To ensure we had a balanced dataset, we calculated value counts for the categorical variables for each circuit and session type. There are more races than qualifying sessions and practices, however, the overall counts for each circuit are fairly balanced. The tables that contain the categorical variable counts can be found here [Checkpoint 4: Evidence & Interpretation](README.md#checkpoint-4-evidence-and-interpretation).

To see if there was a linear relationship between numerical values, we plotted scatterplots for rainfall and lap length. We chose these numerical values specifically because we thought they would pose as important predictors in the model.

![Rainfall](./Images/rainfall_plt.png)

![Lap Length](./Images/lap_len.png)

**4. Initial Model Thoughts**

Because the relationships in the data did not appear linear and the response variable was highly skewed, we decided that traditional linear regression was not the best choice for this problem. Instead, we explored using a Random Forest Regressor.

We chose Random Forest because it can capture nonlinear relationships, is generally resistant to overfitting compared to a single decision tree, and tends to handle noisy data well. Our exploratory analysis suggested that the dataset contained substantial variability as well as several potential outliers, making Random Forest an appealing option.

By combining the predictions of many decision trees, the model can identify complex relationships that may not be captured by simpler approaches. Based on these characteristics, we felt it was a strong candidate for predicting yellow-flag counts.

**5. Initial Model Fit**

Since we have a mix of numerical and categorical features, we one-hot encoded the categorical features using our preprocessing pipeline. No other preprocessing was done to the data besides one-hot encoding.

After preprocessing the data, an initial baseline model was fit with no maximum tree depth and a maximum of 100 trees. The results of this initial fit showed significant signs of overfitting and poor explanation of data variation. The training $R^2$ was 0.896 and test $R^2$ was 0.332. Since the training $R^2$ was significantly higher than the test data $R^2$, this is clear evidence of overfitting. The RMSE was 5.315, meaning the model was off by about 5 flag counts for this model.

Since this model performed so poorly, we decided to use GridSearchCV to find the best hyperparameters. We tested the following parameters:

Maximum Trees: 100, 150, 200, 300  
Maximum Tree Depth: None, 10, 20, 30, 40  
Minimum Sample Splits: 2, 5, 10  
Minimum Leaves: 1, 2, 5

The GridSearchCV found that the best number of trees was 300, with a maximum depth of 20, minimum sample split of 1, and minimum number of leaves of 2.

Using the best parameters, we fit the model again and found the following results:

RMSE = 5.417  
MAE = 3.301  
Test $R^2$ = 0.378  
Train $R^2$ = 0.577

While the overall model overfitting issue improved, the model still fails to explain the overall variance in the data and continues to have a high error rate.

To make sure our results were not overly optimistic, we ran a cross-validation fit using K-fold with a fold of 5. The results from the cross-validation were below:

Average $R^2$: 0.056  
Average RMSE: 5.040  
Average MAE: 3.298

The results show that the model performs very poorly across the splits of unseen data.

The plot below shows the predicted values versus true values for the model.

![Lap Length](./Images/initial_base_fit.png)

The code for the process is found in [Model Evaluation](model_evaluation.ipynb).

## Challenges and decisions along the way

The most challenging part of this project was getting the model to capture the variance in the data. Ultimately, the model was not able to capture that variance accurately. After we fit the model with all the data for session type (races, qualifiers, and practices), we decided to see how the model would perform when fit on just race data. The data shows evidence of class imbalance for this feature, therefore, if we are able to fit a model that improves predictions on just races, it could prove just as useful.

Using the same pipeline we used to fit the initial baseline model, we fit the model using only race session type observations. Using the same best parameters found by the GridSearchCV for the baseline fit, the model gave the following validation metrics:

RMSE = 5.406  
MAE = 3.235  
Test $R^2$ = 0.381  
Train $R^2$ = 0.893

Again, we ran into model overfitting. To find the best parameters, we used the GridSearchCV process again to find the best hyperparameters. The best hyperparameters were a maximum of 200 trees, no maximum depth, minimum leaves of 5, and minimum splits of 2. After running cross-validation using the best hyperparameters, we calculated the following metrics:

Average $R^2$: 0.09  
Average RMSE: 5.02  
Average MAE: 3.35

Again, from the cross-validation, we see that the model performed very poorly with unseen data.

A singular fit of the data results in the following metrics:

RMSE = 5.417  
MAE = 3.301  
Test $R^2$ = 0.378  
Train $R^2$ = 0.577

So, while a singular fit of the data seems like an improvement compared to the model that included all of the session types, we still cannot confidently say that the model is explaining the majority of the variance in the data and predicting accurately. However, we decided this would be our final model since it shows evidence of small improvements.

Another challenge that we ran across was a major outlier affecting the results of our data. When we initially fit the model, it resulted in an $R^2$ of 0.09. After taking a second look at the data, we found an observation that had a yellow-flag count of 82. Most of the observations have 30 or lower flag counts. We did some research into why this particular race had a high flag count and found that the event was experiencing significant technical difficulties that day. Because this observation was abnormal, we decided to exclude it from the dataset. The results mentioned above for the initial baseline fit show the fit after that observation was excluded.

One of the biggest lessons from this project was that collecting more data is not always enough to build a strong predictive model. Even though we gathered weather, track, and location variables, many of the factors that contribute to yellow flags are difficult to measure. Driver decisions, vehicle reliability, race strategy, and unexpected incidents all introduce variability that may not be captured in the available data. As a result, we learned that model performance is often limited by the information available rather than the algorithm itself.

The processes for the procedures mentioned above are found in [Model Evaluation](model_evaluation.ipynb).

## Final outcomes

As mentioned above, the model we chose was race-only data with the parameters that GridSearchCV found.

The predicted versus actual scatterplot is shown below:

![Fitted VS Actual](./Images/race_only_fit.png)

The 10 most important features are shown in the bar chart below:

![Important Features](./Images/important_features.png)

From the important features figure, we see that the most important feature is the Baku circuit track indication, with rainfall, wind direction, and track temperature following. It is still uncertain whether the model is depending heavily on location. We expected rainfall and track temperature to have a higher influence.

Since we fit several models and performed appropriate cross-validation metrics and GridSearchCV methods, we do believe that additional data or a different dataset could produce different results. However, we do not think that any of the models perform well at predicting yellow-flag counts based on the features in the dataset. There are limitations to how accurately we can predict yellow-flag occurrences. It depends on driver actions, car types, car incidents, etc. We would have preferred to predict if a specific driver is more likely to receive a yellow flag over another driver. However, after pulling the data, we found that while the API has a section for driver ID, all of the IDs for that flag were not recorded. Since we wanted to predict something with yellow-flag data, we found creating the dataset used in the model evaluations was the best route.

Although the final model did not achieve the predictive performance we initially hoped for, we were able to learn about the challenges of modeling yellow-flag occurrences. We are satisfied that we were able to bring an $R^2$ of 0.09 from the very first initial fit up to 0.378.

## Note on Random Forest Regressor Limitations

While a Random Forest Regressor appeared to be an appropriate choice for this dataset, it does have several limitations. Since each tree makes predictions based on splits observed during training, the predicted output is bound between the minimum and maximum values. (See [Random Forest Regression: A Complete Guide](https://www.datacamp.com/tutorial/random-forest-regression)) This means for our dataset, if a new observation has a higher yellow-flag count, our model will likely perform poorly if that value has never been seen before by a tree.

A Random Forest Regressor is also more difficult to interpret. The model combines the decisions of hundreds of individual trees, making it difficult to explain exactly why a specific prediction was produced. Explaining why the model chose a specific output is difficult to follow with many trees.

Another limitation is that the model may place heavy importance on specific circuits or categories when the dataset is relatively small. This can make it difficult to determine whether the model is learning meaningful patterns or simply memorizing characteristics of certain tracks.

## What we learned and would do next

From this project, we learned the importance of model tuning, data cleaning, and the overall workflow of implementing a machine learning model on a new dataset. Our data was not normal and could not be used in typical linear regression. With random forest regression, we do not have to check linear regression assumptions on our data. Through many trees' predictions, we were able to get an average estimate from the 200+ trees' chosen predictions. In cleaning and gathering the data, we learned how to streamline a data collection workflow. We also learned how difficult it is to predict data that has a lot of variability. When a yellow flag occurs, so many factors are at play: the drivers, weather patterns, track difficulty, and team decisions. It is hard to capture all of that variability.

If we had more time, and the capability to do so, we would have liked to predict how likely a driver is to receive a yellow flag in a race and predict the likelihood of other, more serious flags occurring in a race. Other serious flags include double yellow, red, black-and-white, etc. We would also consider using different machine learning algorithms to compare them to random forest regression.

## Reproduction, contributions, and sources

**Setup and run instructions:** [Checkpoint 5: Reproduction Draft](README.md#checkpoint-5-reproduction-draft)

**Team Contributions:**
- **Data Gathering:** Bekah & Matthew
- **Data Cleaning:** Bekah & Matthew
- **Data Reproduction Code:** Matthew
- **Exploratory Data Analysis:** Bekah
- **Initial Model Fit Code:** Matthew
- **Model Tuning/Final Fit Code:** Bekah (Matthew Reviewed)
- **Modeling Decisions:** Bekah & Matthew
- **Project Instructions/README File:** Matthew & Bekah
- **Final Project Report:** Bekah (Matthew Reviewed)
- **Presentation Slides:** Matthew (Bekah Reviewed)

**Data Sites**

[Open F1](https://openf1.org/)  
[Wikipedia](https://en.wikipedia.org/wiki/List_of_Formula_One_circuits)

**Random Forest Regressor Library:**

[Scikit Learn](https://scikit-learn.org/stable/modules/generated/sklearn.ensemble.RandomForestRegressor.html)

**Random Forest Regressor Information Guide:**

[Random Forest Regression: A Complete Guide](https://www.datacamp.com/tutorial/random-forest-regression)

**Use of AI in Project:**

AI was used for code debugging, cleaning code pipelines, code organization, and information about random forest regression. AI was **not** used in modeling decisions, project selection, and project report.



