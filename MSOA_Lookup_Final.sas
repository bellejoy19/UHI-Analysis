/*Define library paths for input and output datasets*/
libname MSOA 'C:\Users\belle\GSU Dropbox Dropbox\Belle Stevens\APE2025\Datasets';
libname UHI2temp 'C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/Datasets/New';

/*Import IMD 2019 scores via external SAS script*/
%include "C:\Users\belle\GSU Dropbox Dropbox\Belle Stevens\APE2025\Working Folders\Belle\IncomeDeprivation.sas";

/*Import Child Poverty data (IDACI 2010)*/
PROC IMPORT OUT = WORK.d3 
    DATAFILE = "C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/Datasets/New/Child poverty - IMD 2010 IDACI_July2019.csv" 
    DBMS = CSV REPLACE;
    GETNAMES = YES;
RUN;

/*Filter to MSOA rows and clean metadata*/
DATA d3b;
    SET WORK.d3;
    WHERE Area_Type = 'MSOA';
    KEEP Indicator_ID Area_Code Area_Name Denominator Value;
    RENAME Value = d3 Denominator = Population;
RUN;

/*Strip labels for clean metadata*/
PROC DATASETS lib = work memtype = data;
    modify d3b;
    attrib _all_ label=' ';
RUN;

/*Import Older People Deprivation data (IDAOPI 2010) */
PROC IMPORT OUT = WORK.d9
    DATAFILE = "C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/Datasets/New/Older people deprivation - IMD 2010 IDAOPI_July2019.csv"
    DBMS = CSV REPLACE;
    GETNAMES = YES;
RUN;

/*Filter to MSOA rows and clean metadata*/
DATA d9b;
    SET WORK.d9;
    WHERE Area_Type = 'MSOA';
    KEEP Indicator_ID Area_Code Area_Name Denominator Value;
    RENAME Value = d9 Denominator = Population;
RUN;

/*Strip labels for clean metadata*/
PROC DATASETS lib = work memtype = data;
    modify d9b;
    attrib _all_ label = ' ';
RUN;

/*Merge IMD, Child Poverty, and Older People Deprivation into one MSOA2011 indicator table and sort*/
PROC SQL;
    CREATE TABLE MSOA2011_Indicators AS 
    SELECT
        IMD_MSOA.MSOA_Code,
        IMD_MSOA.MSOA_Name,
        IMD_MSOA.MSOA_IMD_Score,
        IMD_MSOA.Total_Population AS Population_d1,
        d3b.d3 AS Child_Poverty_Score,
        d3b.Population AS Population_d3,
        d9b.d9 AS Older_People_Deprivation_Score,
        d9b.Population AS Population_d9
    FROM imd_msoa
    LEFT JOIN d3b ON IMD_MSOA.MSOA_Code = d3b.Area_Code
    LEFT JOIN d9b ON IMD_MSOA.MSOA_Code = d9b.Area_Code;
QUIT;

PROC SORT data = MSOA2011_Indicators out = MSOA2011_Indicators_sorted; 
	by MSOA_Code; 
RUN;

/*Importing MSOA lookup*/
DATA msoa_lookup_cleanup;
	INFILE "C:\Users\belle\GSU Dropbox Dropbox\Belle Stevens\APE2025\Datasets\MSOALookUp.csv" 
        dsd firstobs=2 missover lrecl=500;
	LENGTH MSOA11CD MSOA21CD LAD22CD $9 MSOA11NM MSOA21NM LAD22NM LAD22NMW $100 CHGIND $1 ObjectId 8;
	INPUT MSOA11CD $ MSOA11NM $ CHGIND $ MSOA21CD $ MSOA21NM $ LAD22CD $ LAD22NM $ LAD22NMW $ ObjectId;
RUN;

/*Create match table with status flag: Match vs No Match and sort*/
PROC SQL;
    CREATE TABLE MSOA.match_table AS
    SELECT 
        MSOA11CD,
        MSOA11NM,
        MSOA21CD,
        MSOA21NM,
        CASE 
            WHEN MSOA11CD = MSOA21CD THEN "Match"
            ELSE "No Match"
        END AS Status length = 15
    FROM work.msoa_lookup_cleanup
    WHERE SUBSTR(MSOA11CD, 1, 1) = 'E';
QUIT;

PROC SORT data = MSOA.match_table out = MSOA.match_table_sorted;
    by MSOA11CD;
RUN;

/*Join indicators with match table to assign 2021 codes and status*/
PROC SQL;
    CREATE TABLE RAW_DATA AS 
    SELECT
        l.MSOA11CD AS MSOA_Code_2011,
        l.MSOA11NM AS MSOA_Name_2011,
        l.MSOA21CD AS MSOA_Code_2021,
        l.MSOA21NM AS MSOA_Name_2021,
        i.MSOA_IMD_Score,
        i.Population_d1,
        i.Child_Poverty_Score,
        i.Population_d3,
        i.Older_People_Deprivation_Score,
        i.Population_d9,
        l.Status,
        (SELECT count(*) 
         FROM MSOA.match_table_sorted AS l2 
         where l2.MSOA11CD = l.MSOA11CD) AS Repetition_Count
    FROM MSOA.match_table_sorted AS l
    LEFT JOIN MSOA2011_Indicators_sorted AS i 
    ON l.MSOA11CD = i.MSOA_Code;
QUIT;

/*Weighted averages for merged 2021 MSOAs*/
PROC SQL;
	CREATE TABLE Weighted_Scores as
	SELECT
		MSOA_Code_2021,
    	sum(MSOA_IMD_Score * Population_d1) / sum(Population_d1) as Weighted_d1,
    	sum(Child_Poverty_Score * Population_d3) / sum(Population_d3) as Weighted_d3,
    	sum(Older_People_Deprivation_Score * Population_d9) / sum(Population_d9) as Weighted_d9
	FROM RAW_DATA
	WHERE Status = "No Match"
	GROUP BY MSOA_Code_2021
	HAVING COUNT(*) > 1;
QUIT;

/*Create final output table with WEIGHTED scores*/
PROC SQL;
	CREATE TABLE OUTPUT AS
	SELECT DISTINCT
        r.MSOA_Code_2021 AS Area_Code,
        r.MSOA_Name_2021 AS Area_Name,
		/* Use weighted score if available, otherwise keep raw */
        COALESCE(w.Weighted_d1, r.MSOA_IMD_Score) AS d1b,
        COALESCE(w.Weighted_d3, r.Child_Poverty_Score) AS d3b,
        COALESCE(w.Weighted_d9, r.Older_People_Deprivation_Score) AS d9b
	FROM RAW_DATA AS r
	LEFT JOIN Weighted_Scores AS w
	ON r.MSOA_Code_2021 = w.MSOA_Code_2021;
QUIT;
