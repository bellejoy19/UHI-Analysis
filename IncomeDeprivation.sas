libname UHI2temp 'C:/Users/belle/GSU Dropbox Dropbox/Belle Stevens/APE2025/Datasets/New';

/*Income Deprivation - IMD 2019*/
proc import out=work.d1b
    datafile="C:\Users\belle\GSU Dropbox Dropbox\Belle Stevens\APE2025\Datasets\New\Deprivation - IMD 2019 income domain_July2019.xlsx"
    dbms=xlsx replace;
    sheet="IMD 2019";
    datarow=2;
    getnames=yes;
run;

data d1b;
    set d1b;
    keep LSOA_code__2011_ LSOA_name__2011_ Index_of_Multiple_Deprivation__I;
    rename 
        LSOA_code__2011_ = LSOA_Code
        LSOA_name__2011_ = LSOA_Name
        Index_of_Multiple_Deprivation__I = IMD_Score;
run;

/*LSOA Population Data - 2019*/
proc import out=work.lsoa_pop
    datafile="C:\Users\belle\GSU Dropbox Dropbox\Belle Stevens\APE2025\Datasets\New\SAPE22DT13-mid-2019-lsoa-Broad_ages-estimates-unformatted.xlsx"
    dbms=xlsx replace;
	sheet="Mid-2019 Persons";
    datarow=6;
	getnames=yes;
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
    from d1b as a
    left join lsoa_pop_clean as b
    on a.LSOA_Code = b.LSOA_Code;
quit;

/*Importing LSOA and MSOA codes*/
proc import out=work.lsoa_msoa_lookup
    datafile="C:\Users\belle\GSU Dropbox Dropbox\Belle Stevens\APE2025\Datasets\New\PCD11_OA11_LSOA11_MSOA11_LAD11_EW_LU_aligned_v2.csv"
    dbms=csv replace;
run;

data lsoa_msoa_trimmed;
    set lsoa_msoa_lookup;
    keep LSOA11CD LSOA11NM MSOA11CD MSOA11NM;
run;

proc sort data=lsoa_msoa_trimmed nodupkey out=lsoa_to_msoa;
    by LSOA11CD;
run;

/*Joining IMD scores into MSOA code*/
proc sql;
    create table imd_msoa as
    select 
        m.MSOA11CD as MSOA_Code,
        m.MSOA11NM as MSOA_Name,
        sum(l.Population) as Total_Population,
        sum(l.Weighted_IMD) as Total_Weighted_IMD,
        calculated Total_Weighted_IMD / calculated Total_Population * 100 as MSOA_IMD_Score
    from lsoa_to_msoa as m
    left join imd_weighted_lsoa as l
    on m.LSOA11CD = l.LSOA_Code
    group by m.MSOA11CD, m.MSOA11NM;
quit;

proc print data=imd_msoa (obs = 50);
run;
