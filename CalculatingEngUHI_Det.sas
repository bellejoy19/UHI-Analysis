libname UHI 'C:\Users\belle\GSU Dropbox Dropbox\Belle Stevens\APE2025\Datasets\SAS_Datasets';

/***************Examining Descriptives*****************************/

proc means data = UHI.mergea min max mean std n nmiss;
var d1b d2 d3b d5 d6 d7 d8 d9b d10 d11 d12 d13;
run;

proc corr data = UHI.mergea;
var d1b d2 d3b d5 d6 d7 d8 d9b d10 d11 d12 d13;
run;

/**********************Calculating the UHI for Determinants****************************************/
/*Standardization*/
proc means data=UHI.mergea min max std n nmiss;
var d1b d2 d3b d5 d6 d7 d8 d9b d10 d11 d12 d13;
output out=UHI_Determinants_Summary
    min=
    max=
    std= /autoname autolabel;
run;

data UHI.mergea_std (drop=_TYPE_ _FREQ_);
    if _N_ = 1 then set UHI_Determinants_Summary;
    set UHI.mergea;
run;

data UHI.mergea_std2;
	set UHI.mergea_std;

	array v{*} d1b d2 d3b d5 d6 d7 d8 d9b d10 d11 d12 d13;
	array minv{*} d1b_min d2_min d3b_min d5_min d6_min d7_min d8_min d9b_min d10_min d11_min d12_min d13_min;
	array maxv{*} d1b_max d2_max d3b_max d5_max d6_max d7_max d8_max d9b_max d10_max d11_max d12_max d13_max;
	array stdv{*} d1b_stddev d2_stddev d3b_stddev d5_stddev d6_stddev d7_stddev d8_stddev d9b_stddev d10_stddev d11_stddev d12_stddev d13_stddev;

	* Theoretical minimums — adjust if needed;
	array mint{12} _temporary_ (0 0 0 0 -0.006 0 0 0 0 0 0 0 0);

	array St1{*} St1_d1b St1_d2 St1_d3b St1_d5 St1_d6 St1_d7 St1_d8 St1_d9b St1_d10 St1_d11 St1_d12 St1_d13;
	array St0{*} St0_d1b St0_d2 St0_d3b St0_d5 St0_d6 St0_d7 St0_d8 St0_d9b St0_d10 St0_d11 St0_d12 St0_d13;

	do i = 1 to dim(St0);
		St1{i} = (v{i} - (minv{i} - (0.01 * stdv{i}))) / (maxv{i} - (minv{i} - (0.01 * stdv{i})));
		St0{i} = (v{i} - mint{i}) / (maxv{i} - mint{i});
	end;

	if _n_ = 1 then putlog St1{1}= v{1}= minv{1}= stdv{1}= maxv{1}=;
	if _n_ = 1 then putlog St0{1}= v{1}= mint{1}= maxv{1}=;

	drop i;
run;

proc means data=UHI.mergea_std2 min max mean std;
	var St1_d1b--St1_d13 St0_d1b--St0_d13;
run;

data UHI.UHI_index;
	set UHI.mergea_std2;
	UHI_score_St1 = geomean(of St1_d1b--St1_d13);
	UHI_score_St0 = geomean(of St0_d1b--St0_d13);
run;

*************SET CONDITIONS FOR MINIMIM MISSING / CHECK TO SEE HOW MANY ARE MISSING ON MULTIPLE*****************;
*************CREATE VARIABLE THAT REPRESENTS CITY*****************;
data UHI.UHI_scores;
	set UHI.mergea_std2;

	* SES domain (deprivation, unemployment, housing);
	UHI_SES0 = geomean(St0_d1b, St0_d3b, of St0_d5 -- St0_d9b);
	UHI_SES1 = geomean(St1_d1b, St1_d3b, of St1_d5 -- St1_d9b);

	* Diet domain (child obesity/excess weight);
	UHI_Diet0 = geomean(of St0_d10 -- St0_d13);
	UHI_Diet1 = geomean(of St1_d10 -- St1_d13);
	UHI_Det0_wt1 = geomean(UHI_SES0, UHI_Diet0, St0_d2, St0_d6);
	UHI_Det1_wt1 = geomean(UHI_SES1, UHI_Diet1, St1_d2, St1_d6);
	UHI_Det0 = geomean(of St0_d1b -- St0_d13);
	UHI_Det1 = geomean(of St1_d1b -- St1_d13);
run;

proc means data=UHI.UHI_scores mean median std min max nmiss;
	var UHI_Det0_wt1 UHI_Det1_wt1 UHI_Det0 UHI_Det1;
run;

proc corr data=UHI.UHI_scores;
	var UHI_Det0_wt1 UHI_Det1_wt1 UHI_Det0 UHI_Det1;
run;
