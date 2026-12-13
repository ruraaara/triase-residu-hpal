# Triase residu HPAL, peringkat rute, dan CO2 per ton umpan.
# Ambang triase = hipotesis berbasis literatur, kecuali yang disebut sumber regulasinya.

set.seed(2026)
dir.create("hasil", showWarnings = FALSE)
sink("hasil/ringkasan_output.txt", split = TRUE)

res <- read.csv("C:/Users/riza4/Downloads/triase-residu-hpal/triase-residu-hpal/data/residu_5studi.csv", stringsAsFactors = FALSE)
rut <- read.csv("C:/Users/riza4/Downloads/triase-residu-hpal/triase-residu-hpal/data/rute_literatur.csv", stringsAsFactors = FALSE)
inp <- read.csv("C:/Users/riza4/Downloads/triase-residu-hpal/triase-residu-hpal/data/rute_input.csv", stringsAsFactors = FALSE)
asm <- read.csv("C:/Users/riza4/Downloads/triase-residu-hpal/triase-residu-hpal/data/asumsi.csv", stringsAsFactors = FALSE)
A <- function(s, k = "tengah") asm[asm$simbol == s, k]

# Ambang
thr <- list(
  TCLP_A = 15,    # mg/L, PP 22/2021 Lamp. XI
  TCLP_B = 2.5,
  S_kons = 0.50,  # GB/T 36704-2018
  S_1    = 1.0,   # Christo dkk., tidak dipakai
  S_baja = 0.10,
  Al2O3  = 2.0,
  Fe_sil = A("thr_sil")  # hipotesis
)

# abu-abu bila |x - ambang| <= u * ambang
zona <- function(x, ambang, u, arah = "maks") {
  if (is.na(x)) return("tidak dilaporkan")
  if (abs(x - ambang) <= u * ambang + 1e-9) return("abu-abu (ukur ulang)")
  if (arah == "maks") { if (x < ambang) "lolos" else "tidak lolos" }
  else                { if (x > ambang) "lolos" else "tidak lolos" }
}

# Gerbang 1: status B3 dari TCLP.
# Tanpa uji TCLP: batas atas lindi Cr6+ = kadar Cr(VI) / 20 (L/S EPA 1311).
LS <- A("LS"); uT <- A("u_TCLP")
thr$Ni_A <- 21; thr$Ni_B <- 3.5
kat1 <- function(x, tA, tB) {
  if (is.na(x)) return(NA_character_)
  hi <- x * (1 + uT)
  if (x > tA) "kategori 1" else if (hi > tA) "abu-abu thd TCLP-A"
  else if (x > tB) "kategori 2" else if (hi > tB) "abu-abu thd TCLP-B" else "di bawah TCLP-B"
}
# kategori ditentukan parameter terburuk
gerbang1 <- function(cr6_tclp, cr6_kadar, cr_tot_tclp, ni_tclp) {
  b <- c(cr6_tclp, cr6_kadar / LS, cr_tot_tclp); b <- b[!is.na(b)]
  cr <- if (length(b)) min(b) else NA
  dasar <- if (!is.na(cr6_tclp)) "TCLP Cr6+" else if (length(b)) "batas atas: min(Cr(VI)/20, TCLP Cr total)" else "-"
  kc <- kat1(cr, thr$TCLP_A, thr$TCLP_B); kn <- kat1(ni_tclp, thr$Ni_A, thr$Ni_B)
  if (is.na(kc) && is.na(kn)) return(c(Cr6 = NA, Ni = NA, status = "belum diuji: wajib TCLP sebelum dan sesudah perlakuan", dasar = "-"))
  ks <- c(Cr6 = kc, Ni = kn); ks <- ks[!is.na(ks)]
  urut <- c("kategori 1", "abu-abu thd TCLP-A", "kategori 2", "abu-abu thd TCLP-B", "di bawah TCLP-B")
  worst <- ks[which.min(match(ks, urut))]
  st <- switch(worst,
               "kategori 1" = paste0("B3 kategori 1 (oleh ", names(worst), "): perlakuan dulu, uji ulang"),
               "kategori 2" = paste0("B3 kategori 2 (oleh ", names(worst), ")"),
               "di bawah TCLP-B" = "di bawah TCLP-B untuk parameter yang diuji (parameter lain tetap wajib)",
               paste0(worst, " (", names(worst), "): ukur ulang"))
  c(Cr6 = round(cr, 2), Ni = ni_tclp, status = st, dasar = dasar)
}

# Gerbang 2: bentuk sulfur -> perlakuan awal
gerbang2 <- function(r) {
  f <- tolower(r$fase_S); out <- character(0)
  if (grepl("sulfat larut", f)) out <- c(out, "pelindian air")
  if (grepl("alunit", f)) {
    if (r$alunit_menyatu_hematit == "ya")
      out <- c(out, "alunit menyatu hematit: dehidrasi 500 C + pelindian asam (Y. Chen), lalu desulfurisasi lanjutan")
    else out <- c(out, "alunit: pelindian basa (Christo) atau dekomposisi saat roasting; awasi gamma-Al2O3")
  }
  if (grepl("gipsum", f)) out <- c(out, "gipsum: roasting dengan CO/CO2 terkontrol (J. Chen); di bawah N2 hanya terdehidrasi")
  if (length(out) == 0) out <- "fase S belum diketahui: XRD dulu"
  paste(out, collapse = "; ")
}

# Gerbang 3: kelayakan Fe
gerbang3 <- function(r, ambang_sil = thr$Fe_sil) {
  if (is.na(r$Fe_silikat_pct))
    return("data fase Fe belum ada: kuantifikasi Fe-silikat/spinel (XRD-Rietveld) sebelum memilih")
  s <- r$Fe_silikat_pct
  if (abs(s - ambang_sil) <= 0.1 * ambang_sil)
    return(sprintf("abu-abu (Fe-silikat %.1f%% dekat ambang %g%%): magnetik layak bersyarat", s, ambang_sil))
  if (s < ambang_sil) "magnetik layak (Fe dominan dalam oksida tereduksi)"
  else "magnetik terbatas: perolehan dibatasi Fe-silikat; pertimbangkan rute suhu tinggi/aditif"
}

cat("=== TABEL 1. Triase lima residu ===\n")
t1 <- do.call(rbind, lapply(seq_len(nrow(res)), function(i) {
  r <- res[i, ]; g1 <- gerbang1(r$TCLP_CrVI_mg_L, r$CrVI_mg_per_kg, r$TCLP_Cr_total_mg_L, r$TCLP_Ni_mg_L)
  rr <- rut$id[rut$umpan == r$id]
  data.frame(id = r$id, studi = r$studi, asal = r$asal_residu,
             Fe_pct = r$Fe_pct, S_pct = r$S_pct, fase_S = r$fase_S,
             G1_Cr6_mgL = g1[["Cr6"]], G1_Ni_mgL = g1[["Ni"]], G1_dasar = g1[["dasar"]], G1_status = g1[["status"]],
             G2_perlakuan_awal = gerbang2(r), G3_kelayakan_Fe = gerbang3(r),
             rute_di_paper = paste(rr, collapse = ","), stringsAsFactors = FALSE)
}))
print(t1[, c("id", "Fe_pct", "S_pct", "G1_Cr6_mgL", "G1_Ni_mgL", "G1_status")])
cat("\nGerbang 1 diuji ulang SETELAH perlakuan (rute dengan data TCLP produk):\n")
for (k in rut$id[!is.na(rut$TCLP_Ni_setelah_mg_L) | !is.na(rut$TCLP_Cr_total_setelah_mg_L)]) {
  r <- rut[rut$id == k, ]
  g <- gerbang1(NA, r$CrVI_setelah_mg_per_kg, r$TCLP_Cr_total_setelah_mg_L, r$TCLP_Ni_setelah_mg_L)
  cat(sprintf("  Rute %s: Cr6+ <= %s mg/L, Ni %s mg/L -> %s\n", k, g[["Cr6"]], g[["Ni"]], g[["status"]]))
}
write.csv(t1, "hasil/tabel1_triase_residu.csv", row.names = FALSE)

cat("\nSensitivitas ambang Fe-silikat (hipotesis) untuk R1 (Christo, 21.3%):\n")
for (a in c(10, 15, 20, 25, 30)) cat(sprintf("  ambang %2d%% -> %s\n", a, gerbang3(res[1, ], a)))

# Produk rute vs spesifikasi
uS <- A("u_S"); uAl <- A("u_Al")
rut$Al2O3_produk <- rut$Al2O3_produk_pct
cat("\n=== Cek spesifikasi produk (S dan Al2O3) ===\n")
cek <- data.frame(rute = rut$id,
                  S = rut$S_produk_pct,
                  S_vs_0.5  = sapply(rut$S_produk_pct, zona, ambang = thr$S_kons, u = uS),
                  S_vs_0.1  = sapply(rut$S_produk_pct, zona, ambang = thr$S_baja, u = uS),
                  Al2O3 = round(rut$Al2O3_produk, 2),
                  Al2O3_vs_2.0 = sapply(rut$Al2O3_produk, zona, ambang = thr$Al2O3, u = uAl))
print(cek)

# neraca massa kasar per ton umpan
cat("\n=== Neraca massa kasar per 1 t umpan kering ===\n")
for (k in c("B", "C")) {
  r <- rut[rut$id == k, ]; u <- res[res$id == r$umpan, ]
  Fe_in <- 1000 * u$Fe_pct / 100
  Fe_out <- Fe_in * r$perolehan_pct / 100
  kons <- Fe_out / (r$Fe_produk_pct / 100)
  cat(sprintf("Rute %s: Fe masuk %.0f kg, Fe ke konsentrat %.0f kg, massa konsentrat %.0f kg", k, Fe_in, Fe_out, kons))
  if (!is.na(r$S_produk_pct)) {
    S_in <- 1000 * u$S_pct / 100; S_k <- kons * r$S_produk_pct / 100
    cat(sprintf(", S masuk %.1f kg, S di konsentrat %.2f kg (S tersisih %.1f%%)", S_in, S_k, 100 * (1 - S_k / S_in)))
  }
  cat("\n")
}
cat("Catatan: rute C menambah 400 kg reagen per t umpan; basis massa paper perlu dicek.\n")

# Monte Carlo panas, reagen, CO2 per ton umpan kering.
# Gerbang ke gerbang: tanpa pengeringan, listrik, produksi reagen, transportasi.
N <- 10000
U <- function(s) runif(N, A(s, "min"), A(s, "maks"))
cp <- U("cp"); eta <- U("eta"); EF <- U("EF")
mc <- list()
for (k in rut$id) {
  T <- rut$suhu_C[rut$id == k]
  heat_GJ <- 1000 * cp * (T - 25) / eta / 1e6
  fos <- heat_GJ * EF; bio <- rep(0, N); reag <- rep(0, N)
  for (j in which(inp$rute == k)) {
    m <- runif(N, inp$kg_per_t_min[j], inp$kg_per_t_maks[j])
    fc <- runif(N, inp$fraksi_C_min[j], inp$fraksi_C_maks[j])
    co2 <- m * fc * 44 / 12
    reag <- reag + m
    if (inp$jenis_karbon[j] == "fosil") fos <- fos + co2
    if (inp$jenis_karbon[j] == "biogenik") bio <- bio + co2
  }
  mc[[k]] <- data.frame(heat_GJ, fos, bio, reag)
}
q <- function(x) quantile(x, c(0.05, 0.5, 0.95))
cat("\n=== Per ton umpan kering: median [P5-P95] ===\n")
t2a <- do.call(rbind, lapply(names(mc), function(k) {
  m <- mc[[k]]; f <- function(x, d = 0) { v <- round(q(x), d); sprintf("%s [%s-%s]", v[2], v[1], v[3]) }
  data.frame(rute = k, panas_GJ = f(m$heat_GJ, 2), reagen_kg = f(m$reag),
             CO2_fosil_kg = f(m$fos), CO2_biogenik_kg = f(m$bio))
}))
print(t2a)

# Skoring rute A, B, C pada skala tetap (bukan min-max antarrute).
# S produk rute C tidak dilaporkan -> skenario optimis / acak / pesimis.
cl <- function(x) pmin(pmax(x, 0), 1)
sk <- function(Fe, S, T, R, Cr) cbind(
  Fe = cl((Fe - 50) / (A("Fe_mag") - 50)), S = cl(1 - S / 1),
  Suhu = cl((1400 - T) / 900), Reagen = cl(1 - R / 500), Cr = cl((3 - Cr) / 2))
ids <- c("A", "B", "C"); rr <- rut[match(ids, rut$id), ]
S_C_feed <- res$S_pct[res$id == "R4"]

skor_matriks <- function(S_C, reagB) {
  S <- rr$S_produk_pct; S[3] <- S_C
  R <- c(mean(mc$A$reag), reagB, mean(mc$C$reag))
  sk(rr$Fe_produk_pct, S, rr$suhu_C, R, rr$skor_risiko_Cr)
}
reagB_tengah <- median(mc$B$reag)
cat("\n=== Skor ternormalisasi per kriteria (skenario optimis untuk S rute C) ===\n")
M0 <- skor_matriks(0.09, reagB_tengah); rownames(M0) <- ids; print(round(M0, 2))
cat("Pemimpin per kriteria:", paste(colnames(M0), ids[apply(M0, 2, which.max)], sep = "=", collapse = ", "), "\n")

w0 <- rep(1 / 5, 5)
cat("\n=== Skor total, bobot sama rata ===\n")
for (sc in c("optimis", "pesimis")) {
  M <- skor_matriks(if (sc == "optimis") 0.09 else S_C_feed, reagB_tengah)
  s <- as.vector(M %*% w0); names(s) <- ids
  cat(sprintf("  %-8s: %s -> urutan %s\n", sc, paste(names(s), round(s, 3), sep = "=", collapse = " "),
              paste(names(sort(s, decreasing = TRUE)), collapse = " > ")))
}

rdir <- function(n, k) { x <- matrix(rexp(n * k), n); x / rowSums(x) }
W <- rdir(N, 5)
peringkat_sim <- function(sc) {
  SC <- switch(sc, optimis = rep(0.09, N), pesimis = rep(S_C_feed, N), acak = runif(N, 0.09, S_C_feed))
  RB <- mc$B$reag
  rk <- matrix(NA, N, 3, dimnames = list(NULL, ids))
  for (i in seq_len(N)) {
    s <- skor_matriks(SC[i], RB[i]) %*% W[i, ]
    rk[i, ] <- rank(-s, ties.method = "min")
  }
  rk
}
cat("\n=== Stabilitas peringkat (", N, "bobot acak Dirichlet) ===\n")
stab <- list()
for (sc in c("optimis", "acak", "pesimis")) {
  rk <- peringkat_sim(sc)
  P <- sapply(ids, function(k) sapply(1:3, function(j) mean(rk[, k] == j)))
  rownames(P) <- paste0("P(peringkat ", 1:3, ")")
  stab[[sc]] <- P
  cat("Skenario S rute C:", sc, "\n"); print(round(P, 3))
}

t2 <- data.frame(rute = rut$id, nama = rut$rute, sumber = rut$sumber, umpan = rut$umpan,
                 suhu_C = rut$suhu_C, Fe_produk = rut$Fe_produk_pct, S_produk = rut$S_produk_pct,
                 Al2O3_produk = round(rut$Al2O3_produk, 2), perolehan = rut$perolehan_pct,
                 definisi_perolehan = rut$definisi_perolehan, skor_Cr = rut$skor_risiko_Cr,
                 stringsAsFactors = FALSE)
t2 <- merge(t2, t2a, by = "rute")
t2$skor_total_bobot_sama <- NA; t2$P_peringkat1_acak <- NA
for (k in ids) {
  t2$skor_total_bobot_sama[t2$rute == k] <- round(sum(M0[k, ] * w0), 3)
  t2$P_peringkat1_acak[t2$rute == k] <- round(stab$acak[1, k], 3)
}
t2$catatan <- ifelse(t2$rute == "C", "skor total memakai S optimis 0.09 (S tidak dilaporkan)",
                     ifelse(t2$rute %in% c("D", "E"), "tidak diperingkat (produk berbeda / bukan rute lengkap)", ""))
write.csv(t2, "hasil/tabel2_rute_skor_intensitas.csv", row.names = FALSE)

# Skenario skala: 100% residu diolah satu rute (bukan prediksi)
V <- c(A("V1"), A("V2"), A("V3"))
cat("\n=== Skenario skala (Mt/tahun, median), jika seluruh residu diolah ===\n")
sk_tab <- do.call(rbind, lapply(c("A", "B", "C"), function(k) {
  m <- mc[[k]]
  do.call(rbind, lapply(seq_along(V), function(i) {
    bahan <- inp[inp$rute == k, ]
    rg <- paste(sprintf("%s %.2f", bahan$bahan, V[i] * (bahan$kg_per_t_min + bahan$kg_per_t_maks) / 2 / 1000), collapse = "; ")
    data.frame(rute = k, volume_Mt = V[i], sumber_volume = asm$sumber[asm$simbol == paste0("V", i)],
               reagen_Mt = rg, CO2_fosil_Mt = round(V[i] * median(m$fos) / 1000, 1),
               CO2_fosil_P5_P95 = sprintf("%.1f-%.1f", V[i] * q(m$fos)[1] / 1000, V[i] * q(m$fos)[3] / 1000),
               CO2_biogenik_Mt = round(V[i] * median(m$bio) / 1000, 2),
               CO2_fosil_Mt_jika_volume_basah = round(V[i] / (1 + A("w_tail")) * median(m$fos) / 1000, 1))
  }))
}))
print(sk_tab[, c("rute", "volume_Mt", "reagen_Mt", "CO2_fosil_Mt", "CO2_fosil_P5_P95")])
write.csv(sk_tab, "hasil/tabel3_skenario_skala.csv", row.names = FALSE)

# Gambar
col_sc <- c("#56B4E9", "#0072B2", "#003F63")
png("hasil/gambar1_stabilitas_peringkat.png", width = 8.5, height = 6.5, units = "cm", res = 400,
    pointsize = 8, family = "serif")
par(mar = c(3.4, 3.6, 0.8, 0.5), mgp = c(2.2, 0.6, 0))
P1 <- rbind(optimis = stab$optimis[1, ], acak = stab$acak[1, ], pesimis = stab$pesimis[1, ]) * 100
lab_rute <- c("A\n(pelindian +\nbiochar)", "B\n(gas CO/CO2)", "C\n(batubara +\nNa2CO3)")
pos <- barplot(P1, beside = TRUE, col = col_sc, border = NA, ylim = c(0, 100), las = 1,
               names.arg = rep("", 3), ylab = "Peluang menjadi peringkat 1 (%)")
axis(1, at = colMeans(pos), labels = lab_rute, tick = FALSE, padj = 0.6, cex.axis = 0.9)
text(pos, P1 + 4, sprintf("%.0f", P1), cex = 0.85)
legend("topright", bty = "n", fill = col_sc, border = NA, title = "Skenario S produk rute C",
       legend = c("optimis (0,09%)", "acak (0,09-4,16%)", "pesimis (4,16%)"), cex = 0.85)
dev.off()

png("hasil/gambar2_co2_per_ton.png", width = 8.5, height = 6.5, units = "cm", res = 400,
    pointsize = 8, family = "serif")
par(mar = c(3.6, 3.6, 0.8, 0.5), mgp = c(2.2, 0.6, 0))
kk <- c("A", "B", "C", "D")
yl <- c(0, 900)
plot(NA, xlim = c(0.5, 4.5), ylim = yl, xaxt = "n", las = 1, xlab = "",
     ylab = expression("kg CO"[2] * " per ton umpan kering"))
abline(h = seq(0, 900, 100), col = "grey92")
axis(1, at = 1:4, labels = c("A, 800 C\npelindian+biochar", "B, 900 C\ngas CO/CO2",
                             "C, 1000 C\nbatubara+Na2CO3", "D, 1400 C\narang PKS"), padj = 0.6, tick = FALSE, cex.axis = 0.8)
for (i in seq_along(kk)) {
  m <- mc[[kk[i]]]
  f <- q(m$fos); x <- i - 0.13
  segments(x, f[1], x, f[3], col = "#D55E00", lwd = 2)
  points(x, f[2], pch = 19, col = "#D55E00", cex = 1.1)
  text(x - 0.08, f[2], round(f[2]), pos = 2, cex = 0.8, offset = 0.1)
  if (max(m$bio) > 0) {
    b <- q(m$bio); x <- i + 0.13
    segments(x, b[1], x, b[3], col = "#009E73", lwd = 2)
    points(x, b[2], pch = 17, col = "#009E73", cex = 1.1)
    text(x + 0.08, b[2], round(b[2]), pos = 4, cex = 0.8, offset = 0.1)
  }
}
legend("topleft", bty = "n", pch = c(19, 17), col = c("#D55E00", "#009E73"), lwd = 2, cex = 0.85,
       legend = c("CO2 fosil (dihitung sbg emisi)", "CO2 biogenik (dilaporkan terpisah)"))
dev.off()

cat("\nSelesai. Keluaran di folder hasil/.\n")
sink()
