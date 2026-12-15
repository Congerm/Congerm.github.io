library(tidyverse)

sessions <- vroom::vroom("Final Project/DATA/formula1_sessions.csv")
lap_times <- vroom::vroom("Final Project/DATA/formula1_lap_times.csv")



ggplot(data=lap_times, x = driver_number, y = lap_times)