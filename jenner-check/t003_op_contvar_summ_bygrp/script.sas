/* jenner-check bundle: exercises macros/source/op_contvar_summ_bygrp.sas
 * from KarlWallendszus/ard-generator unmodified. This "operation" macro
 * computes PROC MEANS summary statistics (n, mean, sd, median, q1, q3,
 * min, max) for a continuous analysis variable grouped by a data grouping
 * variable, then writes the chosen statistic (selected by the `oplabel`
 * argument) back into an outline Analysis Results Dataset (ARD) via a
 * correlated PROC SQL UPDATE.
 *
 * Mock data below stands in for a subject-level continuous measurement
 * (baseline weight, by treatment group) and the outline ARD row shape the
 * real project's outline_ard.sas macro would normally produce.
 */

data work.advs;
    length usubjid $11 trt01p $10 wtbl 8;
    input usubjid $ trt01p $ wtbl;
    datalines;
SUBJ-001 Placebo 68.2
SUBJ-002 Active  74.5
SUBJ-003 Active  81.0
SUBJ-004 Placebo 59.4
SUBJ-005 Active  77.3
SUBJ-006 Placebo 65.1
SUBJ-007 Active  70.8
SUBJ-008 Active  90.2
;
run;

/* Outline ARD: one row expected per treatment group, rawValue starts empty */
data work.ard_out;
    length analysisId methodId operationId $40 resultGroup1_groupvalue $10
        rawValue 8;
    analysisId = "Anls02"; methodId = "Mth02"; operationId = "Mth02_ContVar_Summ_ByGrp_2_Mean";
    resultGroup1_groupvalue = "Placebo"; output;
    analysisId = "Anls02"; methodId = "Mth02"; operationId = "Mth02_ContVar_Summ_ByGrp_2_Mean";
    resultGroup1_groupvalue = "Active"; output;
run;

/* --- macros/source/op_contvar_summ_bygrp.sas, verbatim --- */
%macro op_contvar_summ_bygrp ( analid=, methid=, opid=, oplabel=, groupingids=,
	mode=GEN, dsin=, analvar=, dsout=, debugfl=N );

	%* Parse the groupings;
	%local igrouping ngroupings groupingid groupinglist;
	%let groupinglist = %str();
	%let igrouping = 1;
	%do %while (%scan(&groupingids., &igrouping., '|') ne );
		%let groupingid = %scan(&groupingids., &igrouping., '|');
		%local groupingid&igrouping.;
		%let groupingid&igrouping. = &groupingid.;
		%let groupinglist = &groupinglist. &groupingid.;
		%let igrouping = %eval(&igrouping.+1);
	%end;
	%let ngroupings = %eval(&igrouping.-1);

	%* Calculate statistics;
	%if &mode. = GEN %then %do;
		proc sort data = &dsin.;
			by &groupinglist.;
		proc means data = &dsin. n mean stddev median q1 q3 min max;
			var &analvar.;
			output out=rawres
				n=n mean=mean stddev=sd median=median q1=q1 q3=q3 min=min max=max;
			by &groupinglist.;
		run;
	%end;

	%* Update the ARD from the raw results dataset;
	proc sql;
		update &dsout. as a
			set rawValue = (
				select r.&oplabel.
					from rawres as r
					where
					%do igrouping = 1 %to &&ngroupings;
						%if &igrouping. gt 1 %then %do;
						and
						%end;
						a.resultGroup&igrouping._groupvalue = r.&&groupingid&igrouping.
					%end;
					)
				where a.analysisId = "&analid." and a.methodId = "&methid." and
					a.operationId = "&opid.";
	quit;

	* Tidy up unless in debug mode;
	%if &debugfl. = N %then %do;
		%if &mode. = DEL %then %do;
			proc datasets library=work;
				delete rawres;
			run;
			quit;
		%end;
	%end;

%mend op_contvar_summ_bygrp;

/* Call the macro against the mock data above */
%op_contvar_summ_bygrp(analid=Anls02, methid=Mth02,
	opid=Mth02_ContVar_Summ_ByGrp_2_Mean, oplabel=mean, groupingids=trt01p,
	dsin=work.advs, analvar=wtbl, dsout=work.ard_out);

proc print data=work.ard_out label;
    title "Outline ARD after op_contvar_summ_bygrp (mean baseline weight by TRT01P)";
run;
