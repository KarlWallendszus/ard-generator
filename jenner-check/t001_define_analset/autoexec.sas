/* cap input rows for the captured run */
options obs=100;

/* mdlib/datalib stand in for the ARS metadata library and the ADaM data
   library that the real project points at Windows paths via locate_libs.sas
   / setbase.sas; here they're plain WORK-backed libnames for the bundle */
libname mdlib (work);
libname datalib (work);
