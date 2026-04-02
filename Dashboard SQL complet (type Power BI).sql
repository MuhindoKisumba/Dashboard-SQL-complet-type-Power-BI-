/* =========================================================
    DASHBOARD SQL COMPLET (POSTGRESQL)
   Modules :
   - KPI globaux
   - Activité utilisateurs
   - Sécurité (intrusion)
   - Performance DB
   - Analyse business (ex: employes)
   ========================================================= */


/* =========================================================
   1. KPI GLOBAUX
   ========================================================= */
CREATE OR REPLACE VIEW dashboard_kpi AS
SELECT 
    (SELECT COUNT(*) FROM employes) AS total_employes,
    (SELECT AVG(salaire) FROM employes) AS salaire_moyen,
    (SELECT COUNT(*) FROM alertes_intrusion) AS total_alertes,
    (SELECT COUNT(*) FROM alertes_intrusion WHERE gravite = 'CRITIQUE') AS alertes_critiques;


/* =========================================================
   2. ACTIVITÉ UTILISATEURS
   ========================================================= */
CREATE OR REPLACE VIEW dashboard_users_activity AS
SELECT 
    usename,
    COUNT(*) AS nb_requetes,
    MAX(state) AS statut
FROM pg_stat_activity
GROUP BY usename;


/* =========================================================
   3. SÉCURITÉ (INTRUSION PAR IP)
   ========================================================= */
CREATE OR REPLACE VIEW dashboard_intrusion_ip AS
SELECT 
    ip_source,
    COUNT(*) AS nb_alertes,
    MAX(gravite) AS niveau_max,
    MAX(date_alerte) AS derniere_alerte
FROM alertes_intrusion
GROUP BY ip_source
ORDER BY nb_alertes DESC;


/* =========================================================
   4. ALERTES PAR TYPE
   ========================================================= */
CREATE OR REPLACE VIEW dashboard_alertes_type AS
SELECT 
    type_alerte,
    COUNT(*) AS total
FROM alertes_intrusion
GROUP BY type_alerte
ORDER BY total DESC;


/* =========================================================
   5. PERFORMANCE (REQUÊTES LENTES)
   ========================================================= */
CREATE OR REPLACE VIEW dashboard_slow_queries AS
SELECT 
    query,
    calls,
    total_time,
    mean_time
FROM pg_stat_statements
ORDER BY total_time DESC
LIMIT 20;


/* =========================================================
   6. CONNEXIONS PAR IP
   ========================================================= */
CREATE OR REPLACE VIEW dashboard_connexions_ip AS
SELECT 
    client_addr,
    COUNT(*) AS connexions
FROM pg_stat_activity
GROUP BY client_addr
ORDER BY connexions DESC;


/* =========================================================
   7. ACTIVITÉ TEMPORELLE (ALERTES / HEURE)
   ========================================================= */
CREATE OR REPLACE VIEW dashboard_alertes_time AS
SELECT 
    date_trunc('hour', date_alerte) AS heure,
    COUNT(*) AS nb_alertes
FROM alertes_intrusion
GROUP BY heure
ORDER BY heure;


/* =========================================================
   8. ANALYSE SALARIALE (DISTRIBUTION)
   ========================================================= */
CREATE OR REPLACE VIEW dashboard_salaire_distribution AS
SELECT 
    width_bucket(salaire, 0, 10000, 10) AS tranche,
    COUNT(*) AS nb_employes
FROM employes
GROUP BY tranche
ORDER BY tranche;


/* =========================================================
   9. TOP ANOMALIES (ERREUR / RISQUE)
   ========================================================= */
CREATE OR REPLACE VIEW dashboard_top_anomalies AS
SELECT 
    ip_source,
    message,
    gravite,
    date_alerte
FROM alertes_intrusion
WHERE gravite = 'CRITIQUE'
ORDER BY date_alerte DESC
LIMIT 50;


/* =========================================================
   10. VUE GLOBALE (FORMAT JSON POUR API / FRONTEND)
   ========================================================= */
CREATE OR REPLACE VIEW dashboard_global_json AS
SELECT jsonb_build_object(
    'kpi', (SELECT row_to_json(k) FROM dashboard_kpi k),
    'alertes_par_type', (SELECT jsonb_agg(t) FROM dashboard_alertes_type t),
    'intrusions', (SELECT jsonb_agg(i) FROM dashboard_intrusion_ip i),
    'activite', (SELECT jsonb_agg(a) FROM dashboard_users_activity a)
) AS dashboard;


/* =========================================================
   11. INDEX POUR PERFORMANCE
   ========================================================= */
CREATE INDEX IF NOT EXISTS idx_alertes_date ON alertes_intrusion(date_alerte);
CREATE INDEX IF NOT EXISTS idx_alertes_ip ON alertes_intrusion(ip_source);


/* =========================================================
   12. REQUÊTES POUR AFFICHAGE
   ========================================================= */
-- KPI
SELECT * FROM dashboard_kpi;

-- Graphique alertes
SELECT * FROM dashboard_alertes_time;

-- Top intrusions
SELECT * FROM dashboard_intrusion_ip;

-- Distribution salaires
SELECT * FROM dashboard_salaire_distribution;

-- JSON global
SELECT * FROM dashboard_global_json;
