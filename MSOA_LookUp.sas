libname MSOA 'C:\Users\belle\GSU Dropbox Dropbox\Belle Stevens\APE2025\Datasets';
libname UHI2temp 'C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/Datasets/New';

/* Income Deprivation - IMD 2019 */
%include "C:\Users\belle\GSU Dropbox Dropbox\Belle Stevens\APE2025\Working Folders\Belle\IncomeDeprivation.sas";

/*Child Poverty*/
PROC IMPORT OUT = WORK.d3 
            DATAFILE = "C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/Datasets/New/Child poverty - IMD 2010 IDACI_July2019.csv" 
     		DBMS = CSV REPLACE;
     		GETNAMES = YES;
RUN;

DATA d3b;
SET WORK.d3;
WHERE Area_Type = 'MSOA';
KEEP Indicator_ID Area_Code Area_Name Denominator Value;
RENAME Value = d3 Denominator = Population;
run;

proc datasets lib = work memtype = data;
   modify d3b;
     attrib _all_ label=' ';
run;

/*Older People in Deprivation*/
PROC IMPORT OUT = WORK.d9
    		DATAFILE = "C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/Datasets/New/Older people deprivation - IMD 2010 IDAOPI_July2019.csv"
    		DBMS = CSV REPLACE;
    		GETNAMES = YES;
RUN;

data d9b;
    SET WORK.d9;
	WHERE Area_Type = 'MSOA';
	KEEP Indicator_ID Area_Code Area_Name Denominator Value;
	RENAME Value = d9 Denominator = Population;
run;

proc datasets lib = work memtype = data;
    modify d9b;
    attrib _all_ label = ' ';
run;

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
	FROM IMD_MSOA
	LEFT JOIN d3b ON IMD_MSOA.MSOA_Code = d3b.Area_Code
	LEFT JOIN d9b ON IMD_MSOA.MSOA_Code = d9b.Area_Code;
QUIT;

proc import out = work.msoa_lookup
    datafile = "C:\Users\belle\GSU Dropbox Dropbox\Belle Stevens\APE2025\Datasets\MSOALookUp.csv"
    dbms = csv replace;
    getnames = yes;
run;

data MSOA.match_table;
	length Status $15;
	set work.msoa_lookup;
	where substr(MSOA11CD, 1, 1) = 'E';
	keep MSOA11CD MSOA11NM MSOA21CD MSOA21NM Status;

	if MSOA11CD = MSOA21CD then Status = "Match";
	else Status = "No Match";
run;

proc sort data = MSOA.match_table out = MSOA.match_table_sorted;
    by MSOA11CD;
run;

PROC SQL;
	CREATE TABLE RAW_DATA as
	SELECT
		l.MSOA21CD as MSOA_Code_2021,
		l.MSOA21NM as MSOA_Name_2021,
		l.Status as Status,
		i.*
	FROM MSOA2011_Indicators as i
	LEFT JOIN MSOA.match_table_sorted as l
	ON i.MSOA_Code = l.MSOA11CD;
quit;

proc freq data=RAW_DATA;
	tables MSOA_Code_2021 / out=MSOA21_freq;
run;

proc sql;
	create table RAW_DATA_flagged as
	select a.*, b.count as MSOA21_count
	from RAW_DATA as a
	left join MSOA21_freq as b
	on a.MSOA_Code_2021 = b.MSOA_Code_2021;
quit;

data MSOA2021_Final;
	set RAW_DATA_flagged;
	length IMD Child_Poverty Older_People_Deprivation 8;

	if Status = "Match" then do;
		IMD = MSOA_IMD_Score;
		Child_Poverty = Child_Poverty_Score;
		Older_People_Deprivation = Older_People_Deprivation_Score;
	end;
	else if Status = "No Match" then do;
			if MSOA21_count > 1 then do;  /* MERGE */

/*Help*/

				IMD = MSOA_IMD_Score * Population_d1;


				Child_Poverty = Child_Poverty_Score * Population_d3;


				Older_People_Deprivation = Older_People_Deprivation_Score * Population_d9;
/*Help*/


			end;
			else do;  /* SPLIT */
				IMD = MSOA_IMD_Score;
				Child_Poverty = Child_Poverty_Score;
				Older_People_Deprivation = Older_People_Deprivation_Score;
			end;
		end;
run;


PROC SQL;
	CREATE TABLE OUTPUT AS
	SELECT 
		MSOA_CODE_2021 AS MSOA_CODE,
		MSOA_NAME_2021 AS MSOA_NAME,
		IMD as IMD_Score,
		Child_Poverty as Child_poverty_score,
		Older_People_Deprivation as Older_people_deprivation_Score
	FROM MSOA2021_FINAL
QUIT;

proc print data = OUTPUT(obs = 50);
run;
