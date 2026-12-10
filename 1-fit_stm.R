# welcome to 1-fit_stm.R! #
# fits ONE pooled STM (no view covariate) for a single k on the document-term matrix written by
# 3-stm-scaleup.ipynb, and writes theta + topic labels + diagnostics back for the notebook to read
# the notebook launches this; you can also run it by hand, e.g.
#   Rscript 1-fit_stm.R stm_run/subset 30 100 0 8282 "" 20
# args: <run dir> <k> <max EM iterations> <ngroups (0 = off)> <seed> [prevalence formula, e.g. "~factor(year)", "" = none] [words per topic]

suppressPackageStartupMessages({
  library(Matrix)
  library(stm)
})

args <- commandArgs(trailingOnly = TRUE)
run_dir <- args[1]
k <- as.integer(args[2])
max_em <- as.integer(args[3])
ngroups <- as.integer(args[4])
seed <- as.integer(args[5])
prevalence <- if (length(args) >= 6 && nzchar(args[6])) as.formula(args[6]) else NULL
n_words <- if (length(args) >= 7) as.integer(args[7]) else 20L

out_dir <- file.path(run_dir, paste0("k", k))
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
t0 <- Sys.time()

# load the dtm built in python (rows = unique papers, cols = vocab)
dtm <- as(readMM(file.path(run_dir, "dtm.mtx")), "CsparseMatrix")
vocab <- readLines(file.path(run_dir, "vocab.txt"), encoding = "UTF-8")
meta <- read.csv(file.path(run_dir, "meta.csv"), stringsAsFactors = FALSE)
# stm's own format: one 2-row integer matrix per doc (1-based word index; count)
dtm_t <- as(t(dtm), "CsparseMatrix")  # columns = docs
p <- dtm_t@p
documents <- lapply(seq_len(ncol(dtm_t)), function(j) {
  r <- (p[j] + 1):p[j + 1]
  rbind(as.integer(dtm_t@i[r] + 1L), as.integer(dtm_t@x[r]))
})
corpus <- list(documents = documents, vocab = vocab)
cat(sprintf("k = %d: %d docs, %d terms\n", k, length(corpus$documents), length(corpus$vocab)))

stm_args <- list(documents = corpus$documents, vocab = corpus$vocab, K = k,
                 data = meta, init.type = "Spectral", max.em.its = max_em,
                 seed = seed, verbose = TRUE, reportevery = 10)
if (!is.null(prevalence)) stm_args$prevalence <- prevalence
if (ngroups > 1) stm_args$ngroups <- ngroups  # memoised inference: faster on big corpora
fit <- do.call(stm, stm_args)

# theta: one row per paper, in the same order as meta.csv
theta <- as.data.frame(fit$theta)
colnames(theta) <- paste0("t", seq_len(k))
write.csv(cbind(paper_id = meta$paper_id, theta), file.path(out_dir, "theta.csv"), row.names = FALSE)

# beta: topic-word probabilities (k x vocab), used in python to split each paper's word counts across topics
beta <- exp(fit$beta$logbeta[[1]])
write.csv(beta, file.path(out_dir, "beta.csv"), row.names = FALSE)

# topic labels for the webpage: highest-probability and FREX words
labs <- labelTopics(fit, n = n_words)
topics <- data.frame(topic = seq_len(k),
                     prob = apply(labs$prob, 1, paste, collapse = ", "),
                     frex = apply(labs$frex, 1, paste, collapse = ", "))
write.csv(topics, file.path(out_dir, "topics.csv"), row.names = FALSE)

# diagnostics for choosing k
diag <- data.frame(k = k, n_docs = length(corpus$documents), n_terms = length(corpus$vocab),
                   semantic_coherence = mean(semanticCoherence(fit, corpus$documents)),
                   exclusivity = mean(exclusivity(fit)),
                   em_iterations = length(fit$convergence$bound),
                   converged = isTRUE(fit$convergence$converged),
                   minutes = as.numeric(difftime(Sys.time(), t0, units = "mins")))
write.csv(diag, file.path(out_dir, "diagnostics.csv"), row.names = FALSE)
saveRDS(fit, file.path(out_dir, "fit.rds"))
cat(sprintf("done k = %d in %.1f min\n", k, diag$minutes))
