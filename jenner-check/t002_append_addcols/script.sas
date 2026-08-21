/* jenner-check bundle: exercises macros/source/append_addcols.sas from
 * KarlWallendszus/ard-generator unmodified. The macro appends a "new"
 * dataset onto a "base" dataset, first detecting via PROC CONTENTS +
 * PROC SQL which columns exist in the new dataset but not the base one,
 * widening the base dataset to hold them, then PROC APPENDing and
 * restoring the base dataset's original column order via RETAIN.
 *
 * Mock data below stands in for two per-visit safety datasets that were
 * built from different analysis groupings (a common ARD-generator
 * situation: one output run added a SEVERITY column the other doesn't
 * have yet).
 */

data work.dsbase;
    length usubjid $11 visit $10 value 8;
    input usubjid $ visit $ value;
    datalines;
SUBJ-001 Visit1 12.5
SUBJ-002 Visit1 9.8
SUBJ-003 Visit1 14.1
;
run;

data work.dsnew;
    length usubjid $11 visit $10 value 8 severity $8;
    input usubjid $ visit $ value severity $;
    datalines;
SUBJ-004 Visit2 11.3 MILD
SUBJ-005 Visit2 22.7 SEVERE
;
run;

/* --- macros/source/append_addcols.sas, verbatim --- */
%macro append_addcols ( dsbase=, dsnew=, debugfl=N );

	%* Retrieve lists of columns in each dataset;
	proc contents data = &dsbase. out = contbase;
	proc contents data = &dsnew. out = contnew;
	proc sort data = contbase;
		by varnum;
	proc sort data = contnew;
		by varnum;
	run;

	%* Find any variables which are in the new and not the base dataset;
	%local nnewvars newvars newvartypes newvarlens varlist;
	proc sql;
		select count(*) into :nnewvars
			from contnew n left join contbase b on n.name = b.name
			where b.name is null;
		select n.name, n.type, n.length into
				:newvars separated by ' ', :newvartypes separated by ' ',
				:newvarlens separated by ' '
			from contnew n left join contbase b on n.name = b.name
			where b.name is null
			order by 1;
		select name into :varlist separated by ' '
			from contnew
			order by varnum;
	quit;

	%* Make a working copy of the base dataset adding any new variables;
	data dswork;
		set &dsbase.;
		%if %eval(&nnewvars.) > 0 %then %do;
			%local ivar newvar newvartype newvarlen;
			%do ivar = 1 %to &nnewvars.;
				%let newvar = %scan(&newvars., &ivar., ' ');
				%let newvartype = %scan(&newvartypes., &ivar., ' ');
				%let newvarlen = %scan(&newvarlens., &ivar., ' ');
				%if &newvartype. = 1 %then %do;
					length &newvar. &newvarlen.;
				%end;
				%else %do;
					length &newvar. $&newvarlen.;
				%end;
			%end;
		%end;
	run;

	%* Append new to work dataset;
	proc append base = dswork data = &dsnew.;
	run;
	quit;

	%* Copy work to base dataset using retain to preserve variable order;
	data &dsbase.;
		retain &varlist.;
		set dswork;
	run;

	* Tidy up unless in debug mode;
	%if &debugfl. = N %then %do;
		proc datasets library=work;
			delete contbase contnew dswork;
		run;
		quit;
	%end;

%mend append_addcols;

/* Call the macro against the mock data above */
%append_addcols(dsbase=work.dsbase, dsnew=work.dsnew);

proc print data=work.dsbase label;
    title "dsbase after append_addcols (SEVERITY column added and back-filled as missing)";
run;
