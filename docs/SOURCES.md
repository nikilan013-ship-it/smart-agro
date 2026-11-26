# Sources

Every number the app or poster presents as a fact must point here. Checked 2026-11-24.
Confidence: **H** = crop-specific research/extension, **M** = related crop or general
extension, **L** = single/secondary source or project assumption.

## Tulsi crop facts

| Fact | Value | Source | Conf. |
|---|---|---|---|
| Climate | tropical/sub-tropical; long hot days favour growth & oil | [TNAU Agritech – Tulsi](https://agritech.tnau.ac.in/horticulture/horti_medicinal%20crops_tulsi.html) | H |
| Best range | 22–28 °C, RH 75–80% | [CIMAP Aroma Mission](https://aromamission.cimap.res.in/aromamission/crop-covered-details/Mjk=) | M |
| Cold | frost sensitive; ~10 °C minimum safe at night, growth slows < 15 °C | CIMAP (above); [Bunnings guide](https://www.bunnings.com.au/diy-advice/garden/planting-and-growing/how-to-grow-tulsi-plants-at-home) | L |
| Waterlogging | not tolerated; causes root rot | TNAU (above) | H |
| Irrigation | twice weekly first month, then weekly by rain/soil moisture | TNAU | H |
| Harvest | first at 90 days, then every 75 days; cut 15 cm above ground; sunny days | TNAU | H |
| Harvest stage | TNAU says **full bloom** (for herb/oil yield). Project spec said "pre-flowering" (leaf quality). Present both. | TNAU | H |
| Organic pest control | neem formulations, fish-oil resin soap, botanical extracts; powdery mildew: 0.3% wettable sulphur | TNAU | H |

## Disease / pest conditions

| Rule | Key numbers | Source | Conf. |
|---|---|---|---|
| downy_mildew | infection needs ≥ 4 h free leaf moisture; ~20 °C optimal; sporulation needs ≥ 7.5 h RH ≥ 95% at night, 10–25 °C, none at 28 °C | [Cohen & Ben-Naim 2016, PLoS One 11(5):e0155330](https://pmc.ncbi.nlm.nih.gov/articles/PMC4865134) (sweet basil) | H (sweet basil; holy basil susceptibility not confirmed) |
| botrytis | free water or RH > 90% for several hours; optimum 15–25 °C; 8–12 h wetness | [Bugwood wiki](https://wiki.bugwood.org/Botrytis_cinerea); [UMass Botrytis blight](https://www.umass.edu/agriculture-food-environment/greenhouse-floriculture/fact-sheets/botrytis-blight-of-greenhouse-crops); [UConn fact sheet](https://ipm.cahnr.uconn.edu/wp-content/uploads/sites/3216/2023/12/2023botrytisblightfactsheetfinal.pdf) | M |
| spider_mites_thrips | warm & dry: 20–30 °C, RH 30–50%; > 27 °C & RH < 50% ideal | [UConn spider mites](https://ipm.cahnr.uconn.edu/?p=13904); [Oregon State](https://extension.oregonstate.edu/node/169741) | M |
| powdery_mildew | high RH (> 90%) with **dry** leaf surfaces; 20–27 °C | [UMass greenhouse updates](https://www.umass.edu/agriculture-food-environment/greenhouse-floriculture/greenhouse-updates) (columbine) | L |
| leaf_spot | high RH, long leaf wetness, splashing water; no numeric threshold published | [UF/IFAS PP113](https://edis.ifas.ufl.edu/publication/PP113/pdf); [UMass basil Pseudomonas](https://www.umass.edu/agriculture-food-environment/greenhouse-floriculture/photos/basil-pseudomonas) | M (numbers = project assumption) |
| root_rot | Pythium-type water moulds: saturated soil for several days, poor drainage, over-irrigation | [NC State](https://content.ces.ncsu.edu/pythium-root-rot-in-turf); [Purdue BP-181](https://www.extension.purdue.edu/extmedia/bp/bp-181-w.pdf); [UMass root diseases](https://www.umass.edu/agriculture-food-environment/greenhouse-floriculture/fact-sheets/root-diseases-of-greenhouse-crops); TNAU | M |
| fusarium_wilt | warm, wet conditions; soil-borne; no numeric threshold found | [UF/IFAS PP113](https://edis.ifas.ufl.edu/publication/PP113/pdf); [UMD](https://extension.umd.edu/resource/fusarium-wilt-basil) | L (inspect-only rule) |
| sap_suckers | whitefly develops faster at 24–28 °C; greenhouse whitefly ~98% mortality at 32 °C | [UConn whiteflies](https://ipm.cahnr.uconn.edu/managing-whiteflies-in-the-greenhouse/); Environmental Entomology 29(4) | L (inspect-only rule) |
| heat_stress | above best range 22–28 °C; 35 °C trigger is a project assumption | CIMAP | L |
| cold_stress | growth slows < 15 °C; damage near 10 °C; frost sensitive | CIMAP; Bunnings guide (see Tulsi crop facts) | L |
| underwatering | water weekly by soil moisture; dry level from our sensor calibration (P9) | TNAU irrigation | M |
| overwatering | waterlogging not tolerated, causes root rot | TNAU soil | M |

Rule ids above match `shared/disease_rules.json` (`source: docs/SOURCES.md#<id>`); a test
checks every rule id appears in this file.

## Datasets / licenses
(none yet — add dataset name, URL, license, date before use)


## Other herbs in the app's garden list (basic care, app/lib/src/data/plants.dart)
Only facts stated on these pages are shown (checked 2026-11-25).

| Plant | Facts used | Source | Conf. |
|---|---|---|---|
| Aloe vera (கற்றாழை) | 25–40 °C; well-drained laterite to loamy soil, pH 7.0–8.5; mainly rainfed, 4–5 irrigations in summer; suckers at 90 x 90 cm; harvest 6–7 months; rots in waterlogging | [TNAU Agritech – Aloe](https://agritech.tnau.ac.in/horticulture/horti_medicinal%20crops_aloe.html) | H |
| Mint (புதினா) | well-drained loamy soil rich in organic matter, pH 6.5–7.0; irrigation twice a week; rooted stem cuttings 40 x 40 cm, June–July; first cut about 5 months, then every 3 months | [TNAU Agritech – Mint](https://agritech.tnau.ac.in/horticulture/horti_aromatic%20crops_mint.html) | H |
| Karpooravalli (கற்பூரவல்லி, Plectranthus amboinicus) | none: TNAU has no page (its "medicinal coleus" page is Coleus forskohlii, a different plant) | none | none |

## IKS (traditional knowledge) screen — added 2026-11-26
| Item | Source | Note |
|---|---|---|
| Panchagavya, Jeevamirtham, neem seed kernel extract, mulching | TNAU Agritech organic farming + crop protection sections (agritech.tnau.ac.in) | Site refused connections on 2026-11-26, so no recipe amounts are shown; app says "ask your local agriculture officer". Re-check pages before adding numbers. |
| Herbal uses of tulsi, karpooravalli, aloe, mint | Common traditional home use (Siddha/Ayurveda tradition) | Shown as "traditional use only, not medical advice". Needs teacher/native review. |
| Thirukkural 20, 1031 | Public-domain classical Tamil text | English lines are our own paraphrase. |
| ஆடிப் பட்டம் தேடி விதை; Aadi ≈ 17 Jul–16 Aug | Tamil farming proverb; Tamil calendar month | Dates approximate (Aadi start varies by a day). |
