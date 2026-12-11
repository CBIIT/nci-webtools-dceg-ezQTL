FROM public.ecr.aws/amazonlinux/amazonlinux:2023

RUN dnf -y update \
    && dnf -y install spal-release \
    && dnf -y install \
    cmake \
    nodejs24 \
    R-4.3.2 \
    fribidi-devel \
    lapack-devel \
    blas-devel \
    gsl-devel \
    mpfr-devel \
    openssl-devel \
    libcurl-devel \
    pkg-config \
    python3.13 \
    python3.13-pip \
    git \
    tar \
    htslib-tools \
    bcftools \
    && dnf clean all

# Keep pip dependencies separate from RPM-managed Python packages.
ENV PATH="/opt/venv/bin:${PATH}"
RUN python3.13 -m venv /opt/venv \
    && pip3.13 install --no-cache-dir scipy pandas numpy boto3

RUN mkdir -p /deploy/server /deploy/logs

WORKDIR /deploy/server

# install R packages with renv
COPY server/renv.lock /deploy/server/
COPY server/.Rprofile /deploy/server/
COPY server/renv/activate.R /deploy/server/renv/
COPY server/renv/settings.json /deploy/server/renv/

# Separate downloaded Linux binaries by architecture as well as installed packages.
ARG TARGETARCH

# A lockfile change also invalidates compiled packages built against old headers.
# Copy packages into the image so they work without the build cache.
RUN --mount=type=cache,id=ezqtl-renv-r4.3-v2-${TARGETARCH},sharing=locked,target=/root/.cache/R/renv \
    RENV_PATHS_CACHE="/root/.cache/R/renv/compiled/$(sha256sum renv.lock | cut -c1-64)" \
    RENV_CONFIG_CACHE_SYMLINKS=FALSE RENV_CONFIG_INSTALL_JOBS=2 R -e "\
    Sys.setenv(MAKEFLAGS = '-j1'); \
    repo <- sprintf('https://packagemanager.posit.co/cran/latest/bin/linux/rhel9-%s/%s', R.version[['arch']], substr(getRversion(), 1, 3)); \
    repos <- c(CRAN = repo, SOURCE = 'https://packagemanager.posit.co/cran/latest'); \
    options(Ncpus = 2L, repos = repos, renv.config.repos.override = repos); \
    renv::restore(repos = repos);"

# use build cache for npm packages
COPY server/package*.json /deploy/server/

RUN npm install

# Build emeraLD for the image architecture; upstream's binary is x86-64.
RUN cd /tmp \
    && git clone --depth 1 https://github.com/statgen/emeraLD.git \
    && cd emeraLD \
    && make clean \
    && make -j"$(nproc)" \
    && mv bin/emeraLD /usr/local/bin \
    && rm -rf /tmp/emeraLD

# install ecaviar
RUN cd /tmp \
    && git clone --depth 1 https://github.com/fhormoz/caviar.git \
    && cd caviar/CAVIAR-C++ \
    && g++ ecaviar.cpp PostCal.cpp Util.cpp -std=c++98 -I ./armadillo/include/ -DARMA_DONT_USE_WRAPPER -llapack -lblas -lgslcblas -lgsl -o ./eCAVIAR \
    && mv ./eCAVIAR /usr/local/bin \
    && rm -rf /tmp/caviar

# install system fonts
RUN git clone --depth 1 https://github.com/xtmgah/SigProfilerPlotting /tmp/SigProfilerPlotting \
    && cp /tmp/SigProfilerPlotting/fonts/* /usr/share/fonts/ \
    && fc-cache -fv \
    && rm -rf /tmp/SigProfilerPlotting

# copy the rest of the application
COPY . /deploy/

RUN touch /deploy/server/.env

CMD ["npm", "start"]
