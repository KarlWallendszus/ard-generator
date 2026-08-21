/* jenner-check bundle: exercises macros/source/define_analset.sas from
 * KarlWallendszus/ard-generator unmodified (copied verbatim below the mock
 * data setup). The macro builds a working "analysis set" dataset by reading
 * an ARS-style analysis-set definition (label, condition dataset/variable,
 * and an expression string) from metadata datasets, then filtering the
 * named data library dataset by that expression.
 *
 * Mock data below stands in for the ADaM-style `adam` library and the ARS
 * metadata library (`mdlib`) that the real project reads via LIBNAME
 * statements pointed at Windows paths (see locate_libs.sas / setbase.sas).
 * The analysis set defined here ("Safety population, age >= 18") mirrors
 * the shape of the real analysissets/expressions metadata tables.
 */

/* Metadata library: analysis set definition + its expression */
data mdlib.analysissets;
    length id $40 label $200 condition_dataset $8 condition_variable $8;
    id = "AnlsSet01"; label = "Safety population";
    condition_dataset = "ADSL"; condition_variable = "AGE";
    output;
run;

data mdlib.expressions;
    length id $40 expression $200;
    id = "AnlsSet01";
    expression = "age >= 18";
    output;
run;

/* Data library: subject-level dataset the condition is evaluated against */
data datalib.adsl;
    length usubjid $11 age 8;
    input usubjid $ age;
    datalines;
SUBJ-001 45
SUBJ-002 62
SUBJ-003 17
SUBJ-004 29
SUBJ-005 15
SUBJ-006 71
SUBJ-007 33
SUBJ-008 8
;
run;

/* --- macros/source/define_analset.sas, verbatim --- */
%macro define_analset ( mdlib=, datalib=, analsetid=, dsout=analset );

	* Get analysis set details;
	%local analsetlabel dscond condvar condstr;
	proc sql;
		select a.label, a.condition_dataset, a.condition_variable,
				e.expression
				into :analsetlabel, :dscond, :condvar, :condstr
			from &mdlib..analysissets a join &mdlib..expressions e
				on a.id = e.id
			where a.id = "&analsetid.";
	quit;

	* Create a dataset to define the analysis set population;
	data &dsout. ( keep = usubjid &condvar. );
		set &datalib..&dscond. ( where = (&condstr.) );
	run;

%mend define_analset;

/* Call the macro against the mock data above */
%define_analset(mdlib=mdlib, datalib=datalib, analsetid=AnlsSet01, dsout=analset);

proc print data=analset label;
    title "Safety population (age >= 18)";
run;

proc sql;
    select count(*) as n_in_analysis_set
        from analset;
quit;
