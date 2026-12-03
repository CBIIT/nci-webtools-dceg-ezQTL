options(repos = c(CRAN = sprintf("https://packagemanager.posit.co/cran/latest/bin/linux/rhel9-%s/%s", R.version["arch"], substr(getRversion(), 1, 3))))

# parallelize installation using all available cores
options(Ncpus = parallel::detectCores())
Sys.setenv(MAKEFLAGS = paste0("-j", parallel::detectCores()))

source("renv/activate.R")
