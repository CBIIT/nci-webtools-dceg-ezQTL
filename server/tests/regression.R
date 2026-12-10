# Run from the restored backend environment: Rscript tests/regression.R
# Expectations are recorded from the pre-upgrade image, never during normal tests.
arguments <- commandArgs(trailingOnly = TRUE)
script <- sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE)[1])
server <- normalizePath(file.path(dirname(script), ".."))
scripts <- Sys.getenv("EZQTL_R_SCRIPTS", file.path(server, "services/query_scripts/QTLs"))
baseline_path <- Sys.getenv("EZQTL_R_BASELINE", file.path(server, "tests/fixtures/r-baseline.json"))
record <- "--record-baseline" %in% arguments
scratch <- tempfile("ezqtl-regression-")
dir.create(scratch)
Sys.setenv(APP_SCRIPTS = scripts, OUTPUT_FOLDER = scratch, INPUT_FOLDER = scratch,
           APP_DATA_FOLDER = scratch, DATA_BUCKET = "regression-fixture")
Sys.setenv(R_LIBS = paste(.libPaths(), collapse = .Platform$path.sep))
working_directory <- getwd()
setwd(scratch)
options(readr.show_col_types = FALSE, dplyr.summarise.inform = FALSE)
suppressPackageStartupMessages({
  source(file.path(scripts, "ezQTL_ztw.R"))
  source(file.path(scripts, "qtls.r"))
  source(file.path(dirname(scripts), "wrapper.R"))
  library(broom)
  library(ggasym)
  library(ggridges)
})
expected <- if (record) list() else jsonlite::read_json(baseline_path)$results
observed <- list()
failures <- character()
checks <- 0L
canonical <- function(value) jsonlite::fromJSON(
  jsonlite::toJSON(value, auto_unbox = TRUE, dataframe = "rows", digits = 16, na = "null"),
  simplifyVector = FALSE
)
observe <- function(name, value, tolerance = 1e-7) {
  value <- canonical(value)
  observed[[name]] <<- value
  if (!record) {
    if (is.null(expected[[name]])) stop("Missing baseline expectation: ", name)
    comparison <- all.equal(value, expected[[name]], tolerance = tolerance, check.attributes = FALSE)
    if (!isTRUE(comparison)) stop(name, ": ", paste(comparison, collapse = "; "))
  }
}
check <- function(name, code) {
  checks <<- checks + 1L
  set.seed(104729)
  tryCatch({ force(code); cat("PASS:", name, "\n") }, error = function(error) {
    failures <<- c(failures, paste(name, conditionMessage(error), sep = ": "))
    cat("FAIL:", tail(failures, 1), "\n")
  })
}
expect_error <- function(code, pattern) {
  error <- tryCatch({ force(code); NULL }, error = identity)
  stopifnot(inherits(error, "error"), grepl(pattern, conditionMessage(error)))
}
svg <- function(plot, filename) {
  path <- file.path(scratch, filename)
  ggplot2::ggsave(path, plot = plot, width = 8, height = 6)
  stopifnot(file.info(path)$size > 100, any(grepl("<svg", readLines(path, warn = FALSE))))
}
write_tsv <- function(value, path, header = TRUE) {
  readr::write_delim(value, path, delim = "\t", col_names = header)
}
read_tsv <- function(path, header = TRUE) {
  as.data.frame(readr::read_delim(path, delim = "\t", col_names = header, show_col_types = FALSE))
}

# All fixtures are synthetic; no user data, AWS credentials, or network is needed.
n <- 15L
z <- c(2.1, 3, 1.8, 4.5, 3.2, 2.8, 5, 10, 4.8, 3.5, 2.5, 4, 3.8, 1.5, 2.2)
gwas <- data.frame(chr = "1", pos = 1000 + seq_len(n) * 100, ref = "A", alt = "C",
                   rsnum = paste0("rs", seq_len(n)), pvalue = 2 * pnorm(-z),
                   zscore = z, effect = z * 0.05, se = 0.05)
qtl <- do.call(rbind, lapply(seq_len(3), function(gene) {
  zq <- z * c(0.95, 0.75, -0.65)[gene] + sin(seq_len(n) * gene) * 0.2
  data.frame(gene_id = paste0("gene", gene), gene_symbol = paste0("GENE", gene),
             variant_id = paste(gwas$chr, gwas$pos, "A", "C", sep = ":"),
             rsnum = gwas$rsnum, chr = "1", pos = gwas$pos, ref = "A", alt = "C",
             tss_distance = gwas$pos - 1800, pval_nominal = 2 * pnorm(-abs(zq)),
             slope = zq * 0.05, slope_se = 0.05)
}))
ld <- 0.3 ^ abs(outer(seq_len(n), seq_len(n), "-"))
ld_table <- cbind(gwas[c("chr", "pos", "rsnum", "ref", "alt")], as.data.frame(ld))
request <- "fixture"
out <- file.path(scratch, request)
dir.create(out)
write_tsv(gwas, file.path(out, "ezQTL_input_gwas.txt"))
write_tsv(qtl, file.path(out, "ezQTL_input_qtl.txt"))
write_tsv(ld_table, file.path(out, "ezQTL_input_ld.gz"), FALSE)
samples <- paste0("S", 1:24)
genotype <- rep(0:2, each = 8)
expression <- rbind(2 + 2 * genotype + sin(1:24) * 0.3,
                    4 + cos((1:24) * 0.7) + (1:24) / 30,
                    2 + sin((1:24) * 0.4) * 1.8)
edata <- cbind(data.frame(chr = "1", start = 1700, end = 1900, gene_id = paste0("gene", 1:3)),
               as.data.frame(expression))
names(edata)[-(1:4)] <- samples
gdata <- cbind(data.frame(chr = "1", pos = 1800, ref = "A", alt = "C"), as.data.frame(t(genotype)))
names(gdata)[-(1:4)] <- samples
write_tsv(edata, file.path(out, "expression.txt"))
write_tsv(gdata, file.path(out, "genotype.txt"))
logfile <- file.path(out, "ezQTL.log")

check("GWAS-to-QTL conversion preserves values and API columns", {
  converted <- gwas2qtl(gwas)
  stopifnot(identical(converted$pval_nominal, gwas$pvalue), identical(converted$slope, gwas$effect))
  observe("gwas_to_qtl", converted)
})
check("GWAS scatter correlations and missing-data branch", {
  q <- transform(qtl[qtl$gene_id == "gene1", ], R2 = 0.5)
  result <- locus_alignment_gwas_scatter(gwas, q)
  stopifnot(length(result[[1]][[1]]$pvalue) == n, grepl("rho=", result[[2]]))
  observe("scatter_title", result[[2]])
  observe("scatter_small", locus_alignment_gwas_scatter(gwas[1:3, ], q[1:3, ])[[2]])
})
check("Per-gene Pearson/Spearman statistics and insufficient variants", {
  result <- locus_colocalization_correlation(gwas, qtl)
  stopifnot(is.list(result), is.data.frame(result[[1]]), nrow(result[[1]]) == 3)
  table <- result[[1]]
  stopifnot(all(vapply(table[3:6], is.character, logical(1))))
  table[3:6] <- lapply(table[3:6], as.numeric)
  observe("correlation", table)
  stopifnot(grepl("QC failed", locus_colocalization_correlation(gwas[1:3, ], qtl[qtl$pos <= gwas$pos[3], ])))
})
check("Quantification heatmap reshaping", {
  long <- tidyr::pivot_longer(edata, cols = -c(chr, start, end, gene_id), names_to = "Sample", values_to = "exp")
  long <- dplyr::left_join(long, unique(qtl[c("gene_id", "gene_symbol")]), by = "gene_id")
  observe("heatmap", locus_quantification_heatmap(long)[[1]])
})
check("Genotype/expression joins and JSON contract", {
  info_row <- qtl[8, c("gene_id", "gene_symbol", "variant_id", "rsnum", "chr", "pos", "ref", "alt")]
  info_row$chr <- as.numeric(info_row$chr)
  info <- jsonlite::toJSON(info_row, auto_unbox = TRUE)
  info <- substring(info, 2, nchar(info) - 1)
  result <- jsonlite::fromJSON(locus_alignment_boxplots("expression.txt", "genotype.txt", info, request))
  stopifnot(nrow(result$locus_alignment_boxplots$data[[1]]) == 24)
  observe("boxplot_json", result)
})
check("QC aligns GWAS/QTL/LD rows and rejects allele mismatches", {
  mismatched <- gwas
  mismatched$alt[4] <- "G"
  write_tsv(mismatched, file.path(out, "mismatched.txt"))
  prefix <- file.path(out, "qc")
  coloc_QC(file.path(out, "mismatched.txt"), TRUE,
           file.path(out, "ezQTL_input_qtl.txt"), TRUE,
           file.path(out, "ezQTL_input_ld.gz"), TRUE,
           leadsnp = "rs8", distance = 1000,
           output_plot_prefix = file.path(out, "qc"), output_prefix = prefix, logfile = logfile)
  filtered_gwas <- read_tsv(paste0(prefix, "_gwas.txt"))
  filtered_qtl <- read_tsv(paste0(prefix, "_qtl.txt"))
  filtered_ld <- read_tsv(paste0(prefix, "_ld.gz"), FALSE)
  stopifnot(!"rs4" %in% filtered_gwas$rsnum, identical(filtered_gwas$rsnum, filtered_ld[[3]]))
  observe("qc_gwas", filtered_gwas)
  observe("qc_qtl", filtered_qtl)
  observe("qc_ld", filtered_ld)
})
check("QC rejects empty, malformed, and multi-chromosome input", {
  expect_error(coloc_QC(logfile = logfile), "at least one")
  bad <- gwas; bad$chr[1] <- "2"
  write_tsv(bad, file.path(out, "bad.txt"))
  expect_error(coloc_QC(gwasfile = file.path(out, "bad.txt"), gwasfile_pub = TRUE, logfile = logfile), "chromosome")
  bad <- gwas; bad$effect <- NULL
  write_tsv(bad, file.path(out, "bad.txt"))
  expect_error(coloc_QC(gwasfile = file.path(out, "bad.txt"), gwasfile_pub = TRUE, logfile = logfile), "column names")
})
check("Gzipped LD input remains readable by data.table", {
  input <- data.table::fread(file.path(out, "ezQTL_input_ld.gz"), header = FALSE)
  stopifnot(nrow(input) == n, ncol(input) == n + 5)
  observe("fread_ld", as.matrix(input[, -(1:5)]))
})
check("Expression Pearson/Spearman heatmap and SVG", {
  plot <- locus_quantification_cor(edata, qtl)
  observe("expression_correlations", plot$data)
  svg(plot, "expression-cor.svg")
})
check("Expression density transformations and SVG", {
  plot <- locus_quantification_dis(edata, qtl)
  observe("expression_density", plot$data)
  svg(plot, "expression-density.svg")
})
check("Genotype-group statistics, log transform, and SVG", {
  plot <- locus_quantification_qtl(gdata, edata, "1:1800:A:C", "gene1", log2 = TRUE)
  observe("quantification_data", plot$data)
  statistics <- ggstatsplot::extract_stats(plot)$subtitle_data
  stopifnot(is.data.frame(statistics), "statistic" %in% names(statistics), "p.value" %in% names(statistics))
  observe("quantification_statistics", list(statistic = statistics$statistic, minus_log10_p = -log10(statistics$p.value)))
  svg(plot, "quantification.svg")
  svg(locus_quantification_qtl(gdata, edata, "1:999:A:C", "missing"), "quantification-empty.svg")
})
check("Main calculation response with local population/recombination fixtures", local({
  original_s3 <- getS3File
  had_system <- exists("system", envir = .GlobalEnv, inherits = FALSE)
  if (had_system) original_system <- get("system", envir = .GlobalEnv)
  on.exit({
    assign("getS3File", original_s3, envir = .GlobalEnv)
    if (had_system) assign("system", original_system, envir = .GlobalEnv) else rm("system", envir = .GlobalEnv)
  })
  assign("getS3File", function(key, bucket) {
    stopifnot(identical(key, "ezQTL/1kginfo/integrated_call_samples_v3.20130502.ALL.panel"))
    paste(c("sample\tpop\tsuper_pop\tgender", paste(samples, "CEU", "EUR", rep(1:2, 12), sep = "\t")), collapse = "\n")
  }, envir = .GlobalEnv)
  assign("system", function(command, ...) {
    stopifnot(grepl("Recombination_Rate/CEU.txt.gz", command, fixed = TRUE))
    write_tsv(data.frame(chr = 1, pos = gwas$pos, rate = seq_len(n) / 100,
                         map = seq_len(n) / 1000, filtered = 0), file.path(out, "rc_temp.txt"), FALSE)
    0L
  }, envir = .GlobalEnv)
  response <- main("qtl.txt", "false", "false", "gwas.txt", "ezQTL_input_ld.gz", request,
                   "CEU", "false", "1", "rs8", "false", "false", "false", "false", "false",
                   "1000genomes", "false", "false", "false", "1", "1800", "GRCh37")
  stopifnot(jsonlite::validate(response))
  result <- jsonlite::fromJSON(response)
  stopifnot(length(result$info$messages$errors) == 0, nrow(result$locus_alignment$data[[1]]) == n)
  observe("main_response", result)
}))
check("HyPrColoc adapter, posterior probabilities, SNP scores, JSON, and SVG", {
  source(file.path(scripts, "qtls-locus-colocalization-hyprcoloc.r"))
  response <- locus_colocalization_hyprcoloc("1000", "rs8", "unused", "unused", "ezQTL_input_ld.gz", request)
  stopifnot(jsonlite::validate(response))
  result <- read_tsv(file.path(out, "hyprcoloc.txt"))
  scores <- read_tsv(file.path(out, "hyprcoloc_snpscore.txt"))
  stopifnot(nrow(result) > 0, all(result$posterior_prob >= 0 & result$posterior_prob <= 1), nrow(scores) > 0)
  observe("hyprcoloc_result", result)
  observe("hyprcoloc_scores", scores)
  missing <- jsonlite::fromJSON(locus_colocalization_hyprcoloc("1000", "missing", "unused", "unused", "ezQTL_input_ld.gz", request))
  stopifnot(grepl("not found", missing$error))
})
check("Complete eCAVIAR calculation and R result adapter", {
  annotation_dir <- file.path(scratch, "1kginfo")
  dir.create(annotation_dir)
  file.create(file.path(annotation_dir, "multiallelic_variants.txt"))
  annotation <- file.path(annotation_dir, "SNP_1kginfo.txt")
  write_tsv(gwas[c("chr", "pos", "rsnum")], annotation, FALSE)
  stopifnot(system2("bgzip", c("-f", shQuote(annotation))) == 0)
  stopifnot(system2("tabix", c("-s", "1", "-b", "2", "-e", "2", shQuote(paste0(annotation, ".gz")))) == 0)
  source(file.path(scripts, "qtls-locus-colocalization-ecaviar.r"))
  response <- locus_colocalization_eCAVIAR("unused", "unused", "ezQTL_input_ld.gz", "rs8", "1000", request)
  stopifnot(jsonlite::validate(response))
  result <- read_tsv(file.path(out, "eCAVIAR.txt"))
  result <- result[order(result$gene_id, result$rsnum), ]
  stopifnot(nrow(result) == n * 3, all(result$CLPP >= 0 & result$CLPP <= 1))
  observe("ecaviar_results", result)
})
check("LD subset script preserves SNP ordering for eCAVIAR", {
  subset_dir <- file.path(out, "subset")
  dir.create(file.path(subset_dir, "gene1"), recursive = TRUE)
  snps <- data.frame(gene_id = "gene1", leadsnp = "rs8", included = "yes",
                     rsnum = c("rs8", "rs2", "rs5", "rs2", "rs5"),
                     type = c(rep("ALL", 3), rep("SNP50", 2)))
  write_tsv(snps, file.path(subset_dir, "snps.txt"), FALSE)
  status <- system2(file.path(R.home("bin"), "Rscript"),
    c(shQuote(file.path(scripts, "LD_subset_gene.r")), shQuote(file.path(out, "ezQTL_input_ld.gz")),
      shQuote(subset_dir), "snps.txt"))
  stopifnot(status == 0)
  observe("ecaviar_ld_all", as.matrix(read.table(file.path(subset_dir, "gene1/emerald.LD.txt"))))
  observe("ecaviar_ld_subset", as.matrix(read.table(file.path(subset_dir, "gene1/emerald.50.LD.txt"))))
})
check("Regional LD plotting with indexed synthetic gene annotation", {
  annotation <- file.path(out, "genes.gtf")
  writeLines(c('1\tfixture\texon\t1300\t1400\t.\t+\t.\tgene_id "gene1"; gene_name "GENE1"; transcript_id "t1";',
               '1\tfixture\texon\t2000\t2100\t.\t-\t.\tgene_id "gene2"; gene_name "GENE2"; transcript_id "t2";'), annotation)
  stopifnot(system2("bgzip", c("-f", shQuote(annotation))) == 0)
  stopifnot(system2("tabix", c("-p", "gff", shQuote(paste0(annotation, ".gz")))) == 0)
  plot <- IntRegionalPlot(association_file = file.path(out, "ezQTL_input_gwas.txt"),
                          LDfile = file.path(out, "ezQTL_input_ld.gz"),
                          gtf_tabix_file = paste0(annotation, ".gz"), leadsnp = "rs8")
  svg(plot, "regional-ld.svg")
})
check("PNG export after pruning optional plotting dependencies", {
  path <- file.path(scratch, "expression.png")
  ggplot2::ggsave(path, plot = locus_quantification_dis(edata, qtl), width = 4, height = 3, dpi = 72)
  signature <- readBin(path, what = "raw", n = 8)
  stopifnot(identical(as.integer(signature), c(137L, 80L, 78L, 71L, 13L, 10L, 26L, 10L)))
})

if (length(failures)) {
  cat(paste(failures, collapse = "\n"), "\n")
  stop(length(failures), " of ", checks, " regression checks failed")
}
if (record) {
  versions <- vapply(c("ggplot2", "dplyr", "tidyr", "broom", "ggstatsplot", "hyprcoloc"),
                     function(package) as.character(packageVersion(package)), character(1))
  jsonlite::write_json(list(R = as.character(getRversion()), packages = as.list(versions), results = observed),
                       baseline_path, auto_unbox = TRUE, pretty = TRUE, digits = 16, na = "null", null = "null")
  cat("Recorded pre-upgrade baseline:", baseline_path, "\n")
}
setwd(working_directory)
unlink(scratch, recursive = TRUE)
cat("All", checks, "R regression checks passed.\n")
