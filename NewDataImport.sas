libname UHI2 'C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/DATASETS/New';

%include "C:\Users\belle\GSU Dropbox Dropbox\Belle Stevens\APE2025\Working Folders\Belle\MSOA_Lookup_Final.sas";

/*Income Deprivation*/
DATA d1b;
	SET OUTPUT(keep = Area_Code Area_Name d1b);
RUN;

PROC DATASETS lib = work memtype = DATA;
	modify d1b;
	attrib _all_ label = ' ';
RUN;

proc sort data=d1b nodupkey dupout=dup_d1; by Area_Code; run;

/*Live births*/
PROC IMPORT OUT = WORK.d2
            DATAFILE = "C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/DATASETS/New/Low Birth Weight_July2018-22.csv" 
     		DBMS = CSV REPLACE;
     		GETNAMES = YES;
	 		GUESSINGROWS = MAX;
RUN;

DATA d2b;
SET WORK.d2;
WHERE Area_Type = 'MSOA';
KEEP Area_Code Value;
RENAME Value = d2;
RUN;

PROC DATASETS lib = work memtype = DATA;
   modify d2b;
     attrib _all_ label=' ';
RUN;

/*Child Poverty*/
DATA d3b;
	SET OUTPUT(keep = Area_Code Area_Name d3b);
RUN;

PROC DATASETS lib = work memtype = DATA;
	modify d3b;
	attrib _all_ label = ' ';
RUN;

proc sort data=d3b nodupkey dupout=dup_d3; by Area_Code; run;

/* Unemployment*/
PROC IMPORT OUT = WORK.d5
            DATAFILE = "C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/DATASETS/New/Unemployment_July2024-25.csv"
     		DBMS = CSV REPLACE;
     		GETNAMES = YES;
RUN;

DATA d5b;
  SET WORK.d5;
  WHERE Area_Type = 'MSOA';
  KEEP Area_Code Value;
  RENAME Value = d5;
RUN;

PROC DATASETS lib = work memtype = DATA;
   modify d5b;
     attrib _all_ label=' ';
RUN;

/*Long Term Unemployment*/
PROC IMPORT OUT = WORK.d6
            DATAFILE = "C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/DATASETS/New/Long term unemployment_July2024-25.csv"
            DBMS = CSV REPLACE;
            GETNAMES = YES;
RUN;

DATA d6b;
  SET WORK.d6;
  WHERE Area_Type = 'MSOA';
  KEEP Area_Code Value;
  RENAME Value = d6;
RUN;

PROC DATASETS lib = work memtype = DATA;
   modify d6b;
     attrib _all_ label=' ';
RUN;

/*Central Heating*/
PROC IMPORT OUT = WORK.d7_raw
    DATAFILE = "C:\Users\belle\GSU Dropbox Dropbox\Belle Stevens\APE2025\DATASETS\New\Central heating_July2021.xlsx"
    DBMS = XLSX REPLACE;
    SHEET = "Table 1";
    DATAROW = 4;
    GETNAMES = YES;
RUN;

DATA WORK.d7_step1;
    SET WORK.d7_raw;
	ARRAY ALLVARS[*] _ALL_; /* all variables in dataset order */
    IF SUBSTR(ALLVARS[1],1,3) = 'E02';
    ARRAY VARS[*] _character_;
    DO idx = 1 TO DIM(VARS);
        VARS[idx] = COMPRESS(TRANWRD(VARS[idx],"c","5"));
    END;
    DROP idx;
RUN;

DATA WORK.d7_step2;
    SET WORK.d7_step1;

    /* Create numeric versions */
    NC = input(C, best12.);
    ND = input(D, best12.);
    NE = input(E, best12.);
    NF = input(F, best12.);
    NG = input(G, best12.);
    NH = input(H, best12.);
    NI = input(I, best12.);
    NJ = input(J, best12.);
    NK = input(K, best12.);
    NL = input(L, best12.);
    NM = input(M, best12.);
    NN = input(N, best12.);

    /* Drop old char vars and rename numeric vars back */
    drop C--N;
    rename
        NC = C
        ND = D
        NE = E
        NF = F
        NG = G
        NH = H
        NI = I
        NJ = J
        NK = K
        NL = L
        NM = M
        NN = N
    ;
RUN;

DATA work.d7;
	retain Area_Code central_heat_indicator;
    SET work.d7_step2;
    total_heating = sum(of C--N);
    d7 = 100 - ((C / total_heating) * 100); /* The original DATA showed for no central heating */
    Area_Code = Table_1__Type_of_central_heating; /* Create new variable */
    keep Area_Code d7;
RUN;

PROC DATASETS lib=work memtype=DATA;
    modify d7;
    attrib _all_ label=' ';
RUN;

/*Overcrowding*/
PROC IMPORT out=work.d8
    datafile="C:\Users\belle\GSU Dropbox Dropbox\Belle Stevens\APE2025\DATASETS\New\Overcrowding_July2021.xlsx"
    dbms=xlsx replace;
    sheet="1b";
    datarow=4;
    getnames=yes;
RUN;

DATA work.d8;
    retain Area_code pct_overcrowded;
    SET work.d8;
    /* Sanitize column C */
    C = tranwrd(C, "c", "5");
    /* Convert to numeric */
    a = input(C, best12.);
    b = input(D, best12.);
    c = input(E, best12.);
    d = input(F, best12.);
    total = sum(of a b c d);
    d8 = (a / total) * 100;

    Area_code = Table_1b__Occupancy_rating__bedr;
    keep Area_code d8;
RUN;

PROC DATASETS lib=work memtype=DATA;
    modify d8;
    attrib _all_ label=' ';
RUN;

/*Older People in Deprivation*/
DATA d9b;
	SET OUTPUT(keep = Area_Code Area_Name d9b);
RUN;

PROC DATASETS lib = work memtype = DATA;
	modify d9b;
	attrib _all_ label = ' ';
RUN;

proc sort data=d9b nodupkey dupout=dup_d9; by Area_Code; run;

/* Obese Children - Reception Year */
PROC IMPORT out=work.d10
    datafile="C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/DATASETS/New/Obese children (reception year)_July2021-22-2023-24.csv"
    dbms=csv replace;
    getnames=yes;
    guessingrows=max;
RUN;

DATA d10b;
    SET work.d10;
    where Area_Type = 'MSOA';
    keep Area_Code Value;
    rename Value = d10;
RUN;

PROC DATASETS lib=work memtype=DATA;
    modify d10b;
    attrib _all_ label=' ';
RUN;

/* Obese Children - Year 6 */
PROC IMPORT out=work.d11
    datafile="C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/DATASETS/New/Obese children (year 6)_July2021-22-2023-24.csv"
    dbms=csv replace;
    getnames=yes;
    guessingrows=max;
RUN;

DATA d11b;
    SET work.d11;
    where Area_Type = 'MSOA';
    keep Area_Code Value;
    rename Value = d11;
RUN;

PROC DATASETS lib=work memtype=DATA;
    modify d11b;
    attrib _all_ label=' ';
RUN;

/* Children with Excess Weight - Reception Year */
PROC IMPORT out=work.d12b
    datafile="C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/DATASETS/New/Children with overweight (reception year)_July2021-24.csv"
    dbms=csv replace;
    getnames=yes;
    guessingrows=max;
RUN;

DATA d12b;
    SET work.d12b;
    where Area_Type = 'MSOA';
    keep Area_Code Value;
    rename Value = d12;
RUN;

PROC DATASETS lib=work memtype=DATA;
    modify d12b;
    attrib _all_ label=' ';
RUN;

/* Children with Excess Weight - Year 6 */
PROC IMPORT out=work.d13b
    datafile="C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/DATASETS/New/Children with overweight (year 6)_July2021-24.csv"
    dbms=csv replace;
    getnames=yes;
    guessingrows=max;
RUN;

DATA d13b;
    SET work.d13b;
    where Area_Type = 'MSOA';
    keep Area_Code Value;
    rename Value = d13;
RUN;

PROC DATASETS lib=work memtype=DATA;
    modify d13b;
    attrib _all_ label=' ';
RUN;

PROC sort DATA = d2b nodupkey dupout = dup_d2; by Area_Code; RUN;
PROC sort DATA = d5b nodupkey dupout = dup_d5; by Area_Code; RUN;
PROC sort DATA = d6b nodupkey dupout = dup_d6; by Area_Code; RUN;
PROC sort DATA = d7 nodupkey dupout = dup_d7; by Area_Code; RUN;
PROC sort DATA = d8 nodupkey dupout = dup_d8; by Area_Code; RUN;
PROC sort DATA = d10b nodupkey dupout = dup_d10; by Area_Code; RUN;
PROC sort DATA = d11b nodupkey dupout = dup_d11; by Area_Code; RUN;
PROC sort DATA = d12b nodupkey dupout = dup_d12; by Area_Code; RUN;
PROC sort DATA = d13b nodupkey dupout = dup_d13; by Area_Code; RUN;

DATA UHI2.merged_phe;
    merge
		d1b
        d2b
		d3b
        d5b
        d6b
        d7
        d8
		d9b
        d10b
        d11b
        d12b
        d13b
    ;
    by Area_Code;
RUN;

DATA UHI2.mergea;
    SET UHI2.merged_phe;
	label	
			d1b = '% Income Deprived Hh'
			d2 = '% Low Birth Weight Live'
			d3b = '%Child poverty'
			d5 = '%Unemployed'
			d6 = 'Long-term unemployed rate'
			d7 = '% Hh with central heat'
			d8 = '% Hh overcrowding'
			d9b = '% over 60 in deprivation'
			d10 = '% child obese reception'
			d11 = '% child obese yr 6'
			d12 = '% child excess wgt recp'
			d13 = '% child excess wgt yr6'
	;
RUN;


PROC print DATA = UHI2.mergea (obs = 20);
RUN;

