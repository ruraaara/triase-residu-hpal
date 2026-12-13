# Triase Residu HPAL Nikel: Skrip dan Data Analisis

Repositori ini memuat skrip R dan data masukan untuk bagian analisis pada extended abstract *"Triase Residu HPAL Nikel Berbasis Bentuk Sulfur dan Status Limbah B3 untuk Memilih Jalur Pemulihan Besi di Indonesia"* (EIC College MetalFest ITB 2027). Tujuannya agar seluruh angka dalam naskah dapat diperiksa dan direproduksi.

Skrip melakukan empat hal:

1. **Triase residu (3 gerbang).** Gerbang 1 menilai status B3 dari lindi TCLP (Cr⁶⁺ dan Ni) terhadap PP 22/2021 Lampiran XI. Gerbang 2 memetakan fase pembawa sulfur ke perlakuan awal. Gerbang 3 menilai kelayakan Fe (Fe-silikat, S dan Al₂O₃ produk). Nilai yang berada dalam rentang ketidakpastian di sekitar ambang dinyatakan "abu-abu (ukur ulang)".
2. **Skoring multikriteria rute A, B, dan C** (kadar Fe, S produk, suhu, reagen, risiko Cr) pada skala tetap, dengan kestabilan peringkat diuji melalui 10.000 bobot acak Dirichlet dan tiga skenario untuk S produk rute C yang tidak dilaporkan.
3. **Simulasi Monte Carlo** energi panas, reagen, dan CO₂ (fosil dan biogenik terpisah) per ton umpan kering, dengan batas sistem gerbang ke gerbang (roasting dan reagen, tanpa penambangan, transportasi, dan produksi reagen).
4. **Skenario skala** untuk volume tailing 57; 62,6; dan 176 juta ton per tahun.

> **Catatan penting.** Ambang pada aturan triase adalah **hipotesis berbasis literatur**, bukan standar, kecuali yang disebut sumber regulasinya (PP 22/2021, EPA Method 1311, GB/T 36704-2018). Aturan ini bukan model terlatih karena tidak ada data berlabel. Ambang Fe-silikat 20% diuji sensitivitasnya pada 10–30%, dan seluruh asumsi beserta statusnya tercantum di `data/asumsi.csv`.

## Cara menjalankan

Hanya membutuhkan **base R** (diuji di R 4.3.3); tidak ada paket tambahan.

**RStudio**

1. Unduh repositori ini (tombol **Code → Download ZIP**), lalu ekstrak.
2. Buka `triase-residu-hpal.Rproj` (direktori kerja otomatis diatur ke folder repositori).
3. Buka `triase_dan_peringkat_rute.R`, lalu klik **Source**.

**Terminal**

```bash
Rscript triase_dan_peringkat_rute.R
```

Seed acak ditetapkan (`set.seed(2026)`), sehingga hasil identik pada setiap eksekusi. Keluaran ditulis ulang ke folder `hasil/`.

## Struktur berkas

| Berkas | Isi |
|---|---|
| `triase_dan_peringkat_rute.R` | Skrip utama: triase 3 gerbang, skoring rute, uji kestabilan bobot, Monte Carlo CO₂, skenario skala, dan gambar |
| `data/residu_5studi.csv` | Komposisi lima residu HPAL (Fe, S, Al, SiO₂, fase S, Cr, Cr(VI), TCLP, Fe-silikat, hematit) beserta status verifikasi ke tabel naskah sumber |
| `data/rute_literatur.csv` | Lima rute pemulihan Fe (A–E): kondisi proses, kadar produk, perolehan, TCLP setelah perlakuan, skor risiko Cr, dan apakah masuk peringkat |
| `data/rute_input.csv` | Kebutuhan bahan per ton umpan untuk tiap rute, jenis karbon (fosil/biogenik), dan fraksi C |
| `data/asumsi.csv` | Seluruh parameter (min–tengah–maks), satuan, sumber, basis, dan status (terverifikasi / bersumber / asumsi / hipotesis) |
| `hasil/ringkasan_output.txt` | Ringkasan seluruh keluaran konsol |
| `hasil/tabel1_triase_residu.csv` | Hasil triase tiap residu pada ketiga gerbang |
| `hasil/tabel2_rute_skor_intensitas.csv` | Skor kriteria, peluang peringkat, serta panas, reagen, dan CO₂ per ton |
| `hasil/tabel3_skenario_skala.csv` | Kebutuhan reagen dan CO₂ pada tiga skenario volume |
| `hasil/gambar1_stabilitas_peringkat.png` | Peluang tiap rute menempati peringkat 1–3 |
| `hasil/gambar2_co2_per_ton.png` | Sebaran CO₂ fosil dan biogenik per ton umpan kering |

## Hasil utama

- Rute B (gas CO/CO₂) menempati peringkat 1 pada 74–82% kombinasi bobot di ketiga skenario.
- Median CO₂ fosil per ton umpan kering: rute A 122 kg, rute B 307 kg, rute C 683 kg; rute A menambah 71 kg CO₂ biogenik.
- Residu R2 tergolong B3 kategori 1 karena TCLP Ni 73,16 mg/L (bukan Cr⁶⁺, yang batas atasnya 1,98 mg/L), dan turun ke 2,59 mg/L setelah roasting CO/CO₂.

## Sumber data

Nomor rujukan mengikuti daftar pustaka extended abstract.

| Data | Sumber |
|---|---|
| Residu R1, rute A | [3] Christo dkk. 2026 |
| Residu R2, rute B | [4] J. Chen dkk. 2026 |
| Residu R3, rute E | [5] Y. Chen dkk. 2026 |
| Residu R4, rute C | [2] Bana dkk. 2026 |
| Residu R5, rute D | [6] Setiawan dkk. 2023 |
| Volume tailing dan kadar air | [1] Earthworks 2026 |
| Baku mutu TCLP Cr⁶⁺ dan Ni | [7] PP 22/2021 Lampiran XI |
| Rasio cairan:padatan TCLP | [8] US EPA Method 1311 |
| Batas S dan Al₂O₃ konsentrat | GB/T 36704-2018, dikutip dalam [5] |
| Faktor emisi bahan bakar | [A] IPCC 2006 |
| Kapasitas panas hematit | [B] NIST-JANAF |

Nilai yang tidak dilaporkan dalam naskah sumber dibiarkan `NA` dan tidak diisi dengan tebakan. Kolom `status_verifikasi` dan `status` mencatat tabel atau halaman tempat setiap angka dicocokkan.

### Daftar pustaka

[1] S. H. Emerman, E. Moore, J. Morrill, V. Ncube, P. Personius, and A. Sangadji, "Filtered tailings in Indonesia: The catastrophic failure of a disruptive technology," Earthworks, Washington, DC, USA, Mar. 2026. [Online]. Available: https://earthworks.org/wp-content/uploads/2026/03/filtered_tailings_in_indonesia.pdf

[2] I. S. Bana, L. Shen, Y. Peng, W. Liu, D. M. Siburian, A. Fakhrurozi, M. W. Andriyan, and K. Xu, "Enhancing iron recovery from ultralow-grade laterite HPAL residues via reduction roasting and magnetic separation," *J. Sustain. Metall.*, vol. 12, pp. 1764–1776, 2026, doi: 10.1007/s40831-026-01428-9.

[3] R. T. G. Christo, W. Guan, W. Zhi, and S. E. Margaretha, "Selective impurity removal and magnetite production from laterite HPAL residue using combined leaching and reduction roasting techniques," *Hydrometallurgy*, vol. 245, Art. no. 106865, 2026, doi: 10.1016/j.hydromet.2026.106865.

[4] J. Chen, J. Jiang, X. Zhang, M. Rao, J. Luo, Z. Peng, G. Li, and T. Jiang, "One process encompasses three goals: Desulfurization, magnetization, and detoxification of laterite leaching residue by fine-tuning the reductive roasting procedure," *Sep. Purif. Technol.*, vol. 387, Art. no. 136658, 2026, doi: 10.1016/j.seppur.2025.136658.

[5] Y. Chen, Y. Liao, D. Yu, X. Guo, L. Zhang, and Q. Tian, "Thermal activation of hydronium alunite for selective leaching of Al and S from HPAL residue," *J. Sustain. Metall.*, vol. 12, pp. 2270–2283, 2026, doi: 10.1007/s40831-026-01460-9.

[6] A. Setiawan, S. Harjanto, A. Kawigraha, N. Ikhwani, and M. A. Rhamdhani, "Microstructure evolution and phase transformation of iron produced from the sustainable carbothermic reduction process of high-pressure acid leaching residue," *ACS Omega*, vol. 8, no. 42, pp. 39651–39661, 2023, doi: 10.1021/acsomega.3c05574.

[7] *Peraturan Pemerintah Republik Indonesia Nomor 22 Tahun 2021 tentang Penyelenggaraan Perlindungan dan Pengelolaan Lingkungan Hidup*, Lampiran XI. Jakarta, Indonesia: Pemerintah Republik Indonesia, 2021.

[8] U.S. Environmental Protection Agency, "Method 1311: Toxicity characteristic leaching procedure," in *Test Methods for Evaluating Solid Waste, Physical/Chemical Methods (SW-846)*, Rev. 0. Washington, DC, USA: U.S. EPA, Jul. 1992. [Online]. Available: https://www.epa.gov/sites/default/files/2015-12/documents/1311.pdf

[A] Intergovernmental Panel on Climate Change, *2006 IPCC Guidelines for National Greenhouse Gas Inventories*, vol. 2, Energy, ch. 1, Table 1.4. Hayama, Japan: IGES, 2006.

[B] M. W. Chase, Jr., *NIST-JANAF Thermochemical Tables*, 4th ed., J. Phys. Chem. Ref. Data, Monograph 9. Washington, DC, USA: ACS/AIP, 1998.

## Keterbatasan

- Semua perolehan Fe pada studi sumber hanya mencakup tahap pemisahan magnetik, bukan perolehan keseluruhan proses.
- Basis kering/basah volume tailing tidak disebut dalam sumber; kadar air 8–36% dicatat sebagai koreksi bila diperlukan.
- Ketidakpastian ukur (u = 0,2 untuk TCLP; 0,1 untuk S dan Al₂O₃) adalah asumsi dan sebaiknya diganti dengan ketidakpastian laboratorium.
- Kemungkinan pembentukan kromat pada rute C adalah hipotesis yang belum diuji.

## Lisensi

Kode dirilis dengan lisensi MIT (lihat `LICENSE`). Data turunan dan gambar di `data/` dan `hasil/` dirilis dengan lisensi CC BY 4.0; angka di dalamnya berasal dari publikasi yang dirujuk di atas, dan naskah sumber tidak disertakan di repositori ini.
