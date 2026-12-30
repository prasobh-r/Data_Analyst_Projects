/* =====================================================================
   15_verify_dim_trial_alignment.sql
   Purpose : Check that the columns actual_duration and number_of_facilities of dbo.dim_trial are not swapped.
             SQL Server's BULK INSERT maps CSV columns by POSITION, not by name.
   Use     : run after loading (scripts 02 and 03). Expected: min_months / max_months of every duration band
             fall inside the band (for example 12-23 months: 12 to 23); number of facilities is unrelated to the band.
   ===================================================================== */
USE AACT_Funnel;
GO
/* A: months per duration band (after the fix every band must stay inside its range) */
SELECT t.duration_band, COUNT(*) AS trials,
       MIN(d.actual_duration)       AS min_months,     MAX(d.actual_duration)       AS max_months,
       MIN(d.number_of_facilities)  AS min_facilities, MAX(d.number_of_facilities)  AS max_facilities
FROM dbo.vw_trial_dashboard t
JOIN dbo.dim_trial d ON d.nct_id = t.nct_id
GROUP BY t.duration_band, t.duration_sort
ORDER BY t.duration_sort;
GO
