-- Gives every row its own primary key in the versioned (SCD2) tables of the portfolio schema.
--
-- Before the fix in the app, a save could reuse the id of an earlier row, so several
-- versions (and even different projects) share one id. prosjekt_id is not touched: it is
-- meant to be shared by all versions of a project.
--
-- Within each repeated id, the current row (er_gjeldende = 1), or else the newest one, keeps
-- the id and every other row gets a new one. Only Vedtak stores these ids, so the script
-- stops if Vedtak has rows.
--
-- Runs as a dry run by default: it shows the repeated ids before and after, then rolls back.
-- Set @dry_run = 0 to keep the changes.

SET XACT_ABORT ON;
DECLARE @dry_run BIT = 1;

IF EXISTS (SELECT 1 FROM portfolio.Vedtak)
    THROW 50000, 'portfolio.Vedtak has rows that point to these ids. Stop and check them first.', 1;

-- Repeated ids before
SELECT 'PortfolioProject' AS table_name, COUNT(*) AS rows_total, COUNT(DISTINCT prosjekt_sk_id) AS ids_distinct FROM portfolio.PortfolioProject
UNION ALL SELECT 'Fremskritt', COUNT(*), COUNT(DISTINCT fremskritt_id) FROM portfolio.Fremskritt
UNION ALL SELECT 'Samarbeid', COUNT(*), COUNT(DISTINCT samarbeid_id) FROM portfolio.Samarbeid
UNION ALL SELECT 'Problemstilling', COUNT(*), COUNT(DISTINCT problem_stilling_id) FROM portfolio.Problemstilling
UNION ALL SELECT 'Tiltak', COUNT(*), COUNT(DISTINCT tiltak_id) FROM portfolio.Tiltak
UNION ALL SELECT 'Risikovurdering', COUNT(*), COUNT(DISTINCT risiko_vurdering_id) FROM portfolio.Risikovurdering
UNION ALL SELECT 'Malbilde', COUNT(*), COUNT(DISTINCT malbilde_id) FROM portfolio.Malbilde
UNION ALL SELECT 'Ressursbehov', COUNT(*), COUNT(DISTINCT ressursbehov_id) FROM portfolio.Ressursbehov
UNION ALL SELECT 'DigitaliseringStrategi', COUNT(*), COUNT(DISTINCT digitalisering_strategi_id) FROM portfolio.DigitaliseringStrategi
UNION ALL SELECT 'Ressursbruk', COUNT(*), COUNT(DISTINCT ressursbruk_id) FROM portfolio.Ressursbruk
UNION ALL SELECT 'Vurdering', COUNT(*), COUNT(DISTINCT vurdering_id) FROM portfolio.Vurdering
UNION ALL SELECT 'Finansering', COUNT(*), COUNT(DISTINCT finansering_id) FROM portfolio.Finansering
UNION ALL SELECT 'SamfunnsEffekt', COUNT(*), COUNT(DISTINCT samfunnseffekt_id) FROM portfolio.SamfunnsEffekt
UNION ALL SELECT 'Rapportering', COUNT(*), COUNT(DISTINCT rapporterings_id) FROM portfolio.Rapportering
UNION ALL SELECT 'DeliveryRisk', COUNT(*), COUNT(DISTINCT delivery_risk) FROM portfolio.DeliveryRisk
UNION ALL SELECT 'Avhengigheter', COUNT(*), COUNT(DISTINCT avhengigheter_id) FROM portfolio.Avhengigheter;

BEGIN TRANSACTION;

WITH ranked AS (SELECT prosjekt_sk_id, ROW_NUMBER() OVER (PARTITION BY prosjekt_sk_id ORDER BY er_gjeldende DESC, sist_endret DESC) AS rn FROM portfolio.PortfolioProject)
UPDATE ranked SET prosjekt_sk_id = NEWID() WHERE rn > 1;

WITH ranked AS (SELECT fremskritt_id, ROW_NUMBER() OVER (PARTITION BY fremskritt_id ORDER BY er_gjeldende DESC, sist_endret DESC) AS rn FROM portfolio.Fremskritt)
UPDATE ranked SET fremskritt_id = NEWID() WHERE rn > 1;

WITH ranked AS (SELECT samarbeid_id, ROW_NUMBER() OVER (PARTITION BY samarbeid_id ORDER BY er_gjeldende DESC, sist_endret DESC) AS rn FROM portfolio.Samarbeid)
UPDATE ranked SET samarbeid_id = NEWID() WHERE rn > 1;

WITH ranked AS (SELECT problem_stilling_id, ROW_NUMBER() OVER (PARTITION BY problem_stilling_id ORDER BY er_gjeldende DESC, sist_endret DESC) AS rn FROM portfolio.Problemstilling)
UPDATE ranked SET problem_stilling_id = NEWID() WHERE rn > 1;

WITH ranked AS (SELECT tiltak_id, ROW_NUMBER() OVER (PARTITION BY tiltak_id ORDER BY er_gjeldende DESC, sist_endret DESC) AS rn FROM portfolio.Tiltak)
UPDATE ranked SET tiltak_id = NEWID() WHERE rn > 1;

WITH ranked AS (SELECT risiko_vurdering_id, ROW_NUMBER() OVER (PARTITION BY risiko_vurdering_id ORDER BY er_gjeldende DESC, sist_endret DESC) AS rn FROM portfolio.Risikovurdering)
UPDATE ranked SET risiko_vurdering_id = NEWID() WHERE rn > 1;

WITH ranked AS (SELECT malbilde_id, ROW_NUMBER() OVER (PARTITION BY malbilde_id ORDER BY er_gjeldende DESC, sist_endret DESC) AS rn FROM portfolio.Malbilde)
UPDATE ranked SET malbilde_id = NEWID() WHERE rn > 1;

WITH ranked AS (SELECT ressursbehov_id, ROW_NUMBER() OVER (PARTITION BY ressursbehov_id ORDER BY er_gjeldende DESC, sist_endret DESC) AS rn FROM portfolio.Ressursbehov)
UPDATE ranked SET ressursbehov_id = NEWID() WHERE rn > 1;

WITH ranked AS (SELECT digitalisering_strategi_id, ROW_NUMBER() OVER (PARTITION BY digitalisering_strategi_id ORDER BY er_gjeldende DESC, sist_endret DESC) AS rn FROM portfolio.DigitaliseringStrategi)
UPDATE ranked SET digitalisering_strategi_id = NEWID() WHERE rn > 1;

WITH ranked AS (SELECT ressursbruk_id, ROW_NUMBER() OVER (PARTITION BY ressursbruk_id ORDER BY er_gjeldende DESC, sist_endret DESC) AS rn FROM portfolio.Ressursbruk)
UPDATE ranked SET ressursbruk_id = NEWID() WHERE rn > 1;

WITH ranked AS (SELECT vurdering_id, ROW_NUMBER() OVER (PARTITION BY vurdering_id ORDER BY er_gjeldende DESC, sist_endret DESC) AS rn FROM portfolio.Vurdering)
UPDATE ranked SET vurdering_id = NEWID() WHERE rn > 1;

WITH ranked AS (SELECT finansering_id, ROW_NUMBER() OVER (PARTITION BY finansering_id ORDER BY er_gjeldende DESC, sist_endret DESC) AS rn FROM portfolio.Finansering)
UPDATE ranked SET finansering_id = NEWID() WHERE rn > 1;

WITH ranked AS (SELECT samfunnseffekt_id, ROW_NUMBER() OVER (PARTITION BY samfunnseffekt_id ORDER BY er_gjeldende DESC, sist_endret DESC) AS rn FROM portfolio.SamfunnsEffekt)
UPDATE ranked SET samfunnseffekt_id = NEWID() WHERE rn > 1;

WITH ranked AS (SELECT rapporterings_id, ROW_NUMBER() OVER (PARTITION BY rapporterings_id ORDER BY er_gjeldende DESC, sist_endret DESC) AS rn FROM portfolio.Rapportering)
UPDATE ranked SET rapporterings_id = NEWID() WHERE rn > 1;

WITH ranked AS (SELECT delivery_risk, ROW_NUMBER() OVER (PARTITION BY delivery_risk ORDER BY er_gjeldende DESC, sist_endret DESC) AS rn FROM portfolio.DeliveryRisk)
UPDATE ranked SET delivery_risk = NEWID() WHERE rn > 1;

WITH ranked AS (SELECT avhengigheter_id, ROW_NUMBER() OVER (PARTITION BY avhengigheter_id ORDER BY er_gjeldende DESC, sist_endret DESC) AS rn FROM portfolio.Avhengigheter)
UPDATE ranked SET avhengigheter_id = NEWID() WHERE rn > 1;

-- Repeated ids after: every table should now have ids_distinct = rows_total
SELECT 'PortfolioProject' AS table_name, COUNT(*) AS rows_total, COUNT(DISTINCT prosjekt_sk_id) AS ids_distinct FROM portfolio.PortfolioProject
UNION ALL SELECT 'Fremskritt', COUNT(*), COUNT(DISTINCT fremskritt_id) FROM portfolio.Fremskritt
UNION ALL SELECT 'Samarbeid', COUNT(*), COUNT(DISTINCT samarbeid_id) FROM portfolio.Samarbeid
UNION ALL SELECT 'Problemstilling', COUNT(*), COUNT(DISTINCT problem_stilling_id) FROM portfolio.Problemstilling
UNION ALL SELECT 'Tiltak', COUNT(*), COUNT(DISTINCT tiltak_id) FROM portfolio.Tiltak
UNION ALL SELECT 'Risikovurdering', COUNT(*), COUNT(DISTINCT risiko_vurdering_id) FROM portfolio.Risikovurdering
UNION ALL SELECT 'Malbilde', COUNT(*), COUNT(DISTINCT malbilde_id) FROM portfolio.Malbilde
UNION ALL SELECT 'Ressursbehov', COUNT(*), COUNT(DISTINCT ressursbehov_id) FROM portfolio.Ressursbehov
UNION ALL SELECT 'DigitaliseringStrategi', COUNT(*), COUNT(DISTINCT digitalisering_strategi_id) FROM portfolio.DigitaliseringStrategi
UNION ALL SELECT 'Ressursbruk', COUNT(*), COUNT(DISTINCT ressursbruk_id) FROM portfolio.Ressursbruk
UNION ALL SELECT 'Vurdering', COUNT(*), COUNT(DISTINCT vurdering_id) FROM portfolio.Vurdering
UNION ALL SELECT 'Finansering', COUNT(*), COUNT(DISTINCT finansering_id) FROM portfolio.Finansering
UNION ALL SELECT 'SamfunnsEffekt', COUNT(*), COUNT(DISTINCT samfunnseffekt_id) FROM portfolio.SamfunnsEffekt
UNION ALL SELECT 'Rapportering', COUNT(*), COUNT(DISTINCT rapporterings_id) FROM portfolio.Rapportering
UNION ALL SELECT 'DeliveryRisk', COUNT(*), COUNT(DISTINCT delivery_risk) FROM portfolio.DeliveryRisk
UNION ALL SELECT 'Avhengigheter', COUNT(*), COUNT(DISTINCT avhengigheter_id) FROM portfolio.Avhengigheter;

IF @dry_run = 1
BEGIN
    ROLLBACK TRANSACTION;
    PRINT 'Dry run: nothing was changed. Set @dry_run = 0 to keep the changes.';
END
ELSE
BEGIN
    COMMIT TRANSACTION;
    PRINT 'Committed: every row now has its own id.';
END
