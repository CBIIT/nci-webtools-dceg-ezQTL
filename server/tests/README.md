# R calculation regression checks

Build the backend image from the repository root:

```sh
docker compose build backend
```

Run the regression suite separately in a disposable container:

```sh
docker compose run --rm --no-deps backend npm run test:r
```

Tests are not executed during the image build. With the project R environment
already restored, they can also be run from `server` with `npm run test:r`.

The suite uses synthetic GWAS, QTL, genotype, expression, LD, and gene annotation
fixtures. It checks numerical outputs and JSON contracts against results recorded
with R 4.3.2 and the pre-upgrade packages, and builds SVGs to exercise the plotting
extensions. It covers QC filtering and invalid input, Pearson/Spearman statistics,
expression transformations, genotype-group statistics, the main JSON response,
HyPrColoc probabilities, the complete eCAVIAR path, regional LD plotting, and PNG
export. The main-response test replaces only population/recombination downloads
with local fixtures. No AWS credentials, network access,
or downloaded research datasets are needed.

`fixtures/r-baseline.json` records the original package versions and numerical
expectations. The baseline includes the genotype reshape correction that restricts
`pivot_longer()` to sample columns; the original code incorrectly mixed the text
variant ID into numeric genotype values.

To deliberately record a replacement baseline, first validate the intended
calculation changes against independent expected results, then run the suite in
the trusted reference environment with `--record-baseline`. Normal test runs never
modify the baseline. `EZQTL_R_BASELINE` can select a temporary comparison file, and
`EZQTL_R_SCRIPTS` can select the reference QTL script directory.

These checks exercise representative calculation paths, not every possible
scientific input or the external S3 integration. Numerical comparisons use a
relative tolerance of `1e-7`; SVG checks verify successful rendering rather than
pixel-identical images across plotting versions.

## R 4.3 compatibility

The backend remains on R 4.3.2. The lockfile selects compatible archived releases
of MASS, Matrix, ggstatsplot, and statsExpressions where current CRAN releases
require newer R. Deriv stays at 4.2.0 because 4.3.0 uses newer R C APIs despite its
declared R requirement. These constraints should be revisited when R is upgraded.

RcppEigen stays at 0.3.3.9.4: hyprcoloc's C++ indexing code fails to compile with
the Eigen 3.4 headers in RcppEigen 0.3.4.x. This version also satisfies lme4's
minimum requirement. A previously compiled hyprcoloc in the renv cache can hide
this incompatibility, so validate dependency upgrades with an empty cache.
See the [upstream installation issue](https://github.com/jrs95/hyprcoloc/issues/30).

RcppParallel 6.2.1 uses a dated Posit source archive because its Linux binary
archive failed extraction during the upgrade. Building that source requires
`cmake`, which is installed by the Dockerfile. The renv bootstrap script is
updated alongside the lockfile so it loads the recorded renv version.

The Docker restore configures the Linux binary repository first and its generic
source repository second. Both are necessary with renv 1.3.1: omitting the source
fallback lets its URL resolver prepend the generic repository and compile
packages that have suitable Linux binaries.

## Validate a cold image build

BuildKit keeps renv downloads and installed packages in an architecture-specific
cache. The compiled-package cache is also keyed by the lockfile contents, so a
dependency upgrade cannot reuse packages compiled against previous headers.
Installed packages are copied into the image, so the finished image does not
require that cache. R restores use two package installers and one compiler job
per package.

Use a fresh temporary
[Buildx builder](https://docs.docker.com/build/builders/drivers/docker-container/)
to verify a dependency change without reusing previously compiled R packages.
`--no-cache` alone does not clear cache
mounts. For the x86_64 deployment image, run from the repository root:

```sh
check_builder="ezqtl-r-check-$(date +%s)"
docker buildx create --name "$check_builder" --driver docker-container
docker buildx build --builder "$check_builder" --platform=linux/amd64 --load \
  -f docker/backend.dockerfile -t ezqtl-backend:r-check .
docker buildx rm "$check_builder"
docker run --rm --platform=linux/amd64 --network=none \
  ezqtl-backend:r-check npm run test:r
```

Use `linux/arm64` in both commands to validate a native Apple Silicon build.
