libname UHI2 'C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/Datasets/New';

/* Income Deprivation - IMD 2019 */
PROC IMPORT OUT=WORK.d1
    DATAFILE="C:\Users\belle\GSU Dropbox Dropbox\Belle Stevens\APE2025\Datasets\New\Deprivation - IMD 2019 income domain_July2019.xlsx"
    DBMS=xlsx replace;
    SHEET="IMD 2019";
    DATAROW=2;
    GETNAMES=yes;
run;

data d1;
    set d1;
    keep LSOA_code__2011_ LSOA_name__2011_ Index_of_Multiple_Deprivation__I;
    rename 
        LSOA_code__2011_ = LSOA_Code
        LSOA_name__2011_ = LSOA_Name
        Index_of_Multiple_Deprivation__I = IMD_Score;
run;

/*LSOA Population Data - 2019*/
PROC IMPORT OUT=WORK.lsoa_pop
    DATAFILE="C:\Users\belle\GSU Dropbox Dropbox\Belle Stevens\APE2025\Datasets\New\SAPE22DT13-mid-2019-lsoa-Broad_ages-estimates-unformatted.xlsx"
    DBMS=xlsx replace;
	SHEET="Mid-2019 Persons";
    DATAROW=6;
	GETNAMES=yes;
run;

data lsoa_pop_clean;
    set lsoa_pop;
    keep Contents B G;
    rename 
        Contents = LSOA_Code
        B = LSOA_Name
        G = Population;
run;

/*Table combining IMD code and population*/
proc sql;
    create table imd_weighted_lsoa as
    select 
        a.LSOA_Code,
        a.LSOA_Name,
		a.IMD_Score,
        b.Population,
        (a.IMD_Score * b.Population) / 100 as Weighted_IMD
    from d1 as a
    left join lsoa_pop_clean as b
    on a.LSOA_Code = b.LSOA_Code;
quit;

/*Importing LSOA and MSOA codes*/
PROC IMPORT OUT=WORK.lsoa_msoa_lookup
    DATAFILE="C:\Users\belle\GSU Dropbox Dropbox\Belle Stevens\APE2025\Datasets\New\PCD11_OA11_LSOA11_MSOA11_LAD11_EW_LU_aligned_v2.csv"
    DBMS=csv replace;
    GETNAMES=yes;
run;

data lsoa_msoa_trimmed;
    set lsoa_msoa_lookup;
    keep LSOA11CD LSOA11NM MSOA11CD MSOA11NM;
run;

proc sort data=lsoa_msoa_trimmed nodupkey out=lsoa_to_msoa;
    by LSOA11CD;
run;

/*Combining Codes and values*/
proc sql;
    create table imd_msoa_base as
    select 
        l.LSOA_Code,
        l.LSOA_Name,
        m.MSOA11CD as MSOA_Code,
        m.MSOA11NM as MSOA_Name,
        l.Population,
        l.Weighted_IMD
    from imd_weighted_lsoa as l
    left join lsoa_to_msoa as m
    on l.LSOA_Code = m.LSOA11CD;
quit;

proc sql;
    create table d1b as
    select 
        MSOA_Code as Area_Code,
        MSOA_Name,
        sum(Population) as Total_Population,
        sum(Weighted_IMD) as Total_Weighted_IMD,
        (calculated Total_Weighted_IMD / calculated Total_Population) * 100 as d1
    from imd_msoa_base
    group by MSOA_Code, MSOA_Name;
quit;

/*Live births*/
PROC IMPORT OUT = WORK.d2
            DATAFILE = "C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/Datasets/New/Low Birth Weight_July2018-22.csv" 
     		DBMS = CSV REPLACE;
     		GETNAMES = YES;
	 		GUESSINGROWS = MAX;
RUN;

data d2b;
set WORK.d2;
WHERE Area_Type = 'MSOA';
KEEP Indicator_ID Area_Code Value;
RENAME Value = d2;
run;

proc datasets lib = work memtype = data;
   modify d2b;
     attrib _all_ label=' ';
run;

/*Child Poverty*/
PROC IMPORT OUT = WORK.d3 
            DATAFILE = "C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/Datasets/New/Child poverty - IMD 2010 IDACI_July2019.csv" 
     		DBMS = CSV REPLACE;
     		GETNAMES = YES;
RUN;

data d3b;
set WORK.d3;
WHERE Area_Type = 'MSOA';
KEEP Indicator_ID Area_Code Value;
RENAME Value = d3;
run;

proc datasets lib = work memtype = data;
   modify d3b;
     attrib _all_ label=' ';
run;	

/* Unemployment*/
PROC IMPORT OUT = WORK.d5
            DATAFILE = "C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/Datasets/New/Unemployment_July2024-25.csv"
     		DBMS = CSV REPLACE;
     		GETNAMES = YES;
RUN;

data d5b;
  set WORK.d5;
  WHERE Area_Type = 'MSOA';
  KEEP Indicator_ID Area_Code Value;
  RENAME Value = d5;
run;

proc datasets lib = work memtype = data;
   modify d5b;
     attrib _all_ label=' ';
run;

/*Long Term Unemployment*/
PROC IMPORT OUT = WORK.d6
            DATAFILE = "C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/Datasets/New/Long term unemployment_July2024-25.csv"
            DBMS = CSV REPLACE;
            GETNAMES = YES;
RUN;

data d6b;
  SET WORK.d6;
  WHERE Area_Type = 'MSOA';
  KEEP Indicator_ID Area_Code Value;
  RENAME Value = d6;
run;

proc datasets lib = work memtype = data;
   modify d6b;
     attrib _all_ label=' ';
run;

/*Central Heating*/
PROC IMPORT OUT = WORK.d7_raw
    DATAFILE = "C:\Users\belle\GSU Dropbox Dropbox\Belle Stevens\APE2025\Datasets\New\Central heating_July2021.xlsx"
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

data work.d7;
	retain Area_Code central_heat_indicator;
    set work.d7_step2;
    total_heating = sum(of C--N);
    d7 = 100 - ((C / total_heating) * 100); /* The original data showed for no central heating */
    Area_Code = Table_1__Type_of_central_heating; /* Create new variable */
    keep Area_Code d7;
run;

proc datasets lib=work memtype=data;
    modify d7;
    attrib _all_ label=' ';
run;

/*Overcrowding*/
proc import out=work.d8
    datafile="C:\Users\belle\GSU Dropbox Dropbox\Belle Stevens\APE2025\Datasets\New\Overcrowding_July2021.xlsx"
    dbms=xlsx replace;
    sheet="1b";
    datarow=4;
    getnames=yes;
run;

data work.d8;
    retain Area_code pct_overcrowded;
    set work.d8;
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
run;

proc datasets lib=work memtype=data;
    modify d8;
    attrib _all_ label=' ';
run;

/*Older People in Deprivation*/
proc import out=work.d9
    datafile="C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/Datasets/New/Older people deprivation - IMD 2010 IDAOPI_July2019.csv"
    dbms=csv replace;
    getnames=yes;
    guessingrows=max;
run;

data d9b;
    set work.d9;
    where Area_Type = 'MSOA';
    keep Indicator_ID Area_Code Value;
    rename Value = d9;
run;

proc datasets lib=work memtype=data;
    modify d9b;
    attrib _all_ label=' ';
run;

/* Obese Children - Reception Year */
proc import out=work.d10
    datafile="C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/Datasets/New/Obese children (reception year)_July2021-22-2023-24.csv"
    dbms=csv replace;
    getnames=yes;
    guessingrows=max;
run;

data d10b;
    set work.d10;
    where Area_Type = 'MSOA';
    keep Indicator_ID Area_Code Value;
    rename Value = d10;
run;

proc datasets lib=work memtype=data;
    modify d10b;
    attrib _all_ label=' ';
run;


/* Obese Children - Year 6 */
proc import out=work.d11
    datafile="C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/Datasets/New/Obese children (year 6)_July2021-22-2023-24.csv"
    dbms=csv replace;
    getnames=yes;
    guessingrows=max;
run;

data d11b;
    set work.d11;
    where Area_Type = 'MSOA';
    keep Indicator_ID Area_Code Value;
    rename Value = d11;
run;

proc datasets lib=work memtype=data;
    modify d11b;
    attrib _all_ label=' ';
run;

/* Children with Excess Weight - Reception Year */
proc import out=work.d12b
    datafile="C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/Datasets/New/Children with overweight (reception year)_July2021-24.csv"
    dbms=csv replace;
    getnames=yes;
    guessingrows=max;
run;

data d12b;
    set work.d12b;
    where Area_Type = 'MSOA';
    keep Indicator_ID Area_Code Value;
    rename Value = d12;
run;

proc datasets lib=work memtype=data;
    modify d12b;
    attrib _all_ label=' ';
run;

/* Children with Excess Weight - Year 6 */
proc import out=work.d13b
    datafile="C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/Datasets/New/Children with overweight (year 6)_July2021-24.csv"
    dbms=csv replace;
    getnames=yes;
    guessingrows=max;
run;

data d13b;
    set work.d13b;
    where Area_Type = 'MSOA';
    keep Indicator_ID Area_Code Value;
    rename Value = d13;
run;

proc datasets lib=work memtype=data;
    modify d13b;
    attrib _all_ label=' ';
run;
	
proc sort data=d1b nodupkey dupout=dup_d1; by Area_Code; run;
proc sort data=d2b nodupkey dupout=dup_d2; by Area_Code; run;
proc sort data=d3b nodupkey dupout=dup_d3; by Area_Code; run;
proc sort data=d5b nodupkey dupout=dup_d5; by Area_Code; run;
proc sort data=d6b nodupkey dupout=dup_d6; by Area_Code; run;
proc sort data=d7 nodupkey dupout=dup_d7; by Area_Code; run;
proc sort data=d8 nodupkey dupout=dup_d8; by Area_Code; run;
proc sort data=d9b nodupkey dupout=dup_d9; by Area_Code; run;
proc sort data=d10b nodupkey dupout=dup_d10; by Area_Code; run;
proc sort data=d11b nodupkey dupout=dup_d11; by Area_Code; run;
proc sort data=d12b nodupkey dupout=dup_d12; by Area_Code; run;
proc sort data=d13b nodupkey dupout=dup_d13; by Area_Code; run;

data UHI2.merged_phe;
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
run;

data UHI2.mergea;
    set UHI2.merged_phe;
	label	
			d1='% Income Deprived Hh'
			d2='% Low Birth Weight Live'
			d3='%Child poverty'
			d5='%Unemployed'
			d6='Long-term unemployed rate'
			d7='% Hh with central heat'
			d8='% Hh overcrowding'
			d9='% over 60 in deprivation'
			d10='% child obese reception'
			d11='% child obese yr 6'
			d12='% child excess wgt recp'
			d13='% child excess wgt yr6'
	;
run;






