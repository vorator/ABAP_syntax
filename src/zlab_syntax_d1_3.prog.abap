*&---------------------------------------------------------------------*
*& Report ZLAB_SYNTAX_D1_3
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT ZLAB_SYNTAX_D1_3.

*----------------------------------------------------------------------*
* 1. String Templates (|...|), Formating e Concatenation (&&)
*----------------------------------------------------------------------*
TYPES:
  ty_amount TYPE p LENGTH 8 DECIMALS 2,
  ty_char10 TYPE c LENGTH 10,
  ty_numc10 TYPE n LENGTH 10.

DATA(lv_doc_c) = CONV ty_char10( '45' ).
DATA(lv_doc_n) = CONV ty_numc10( '45' ).      " saves '0000000045'
DATA(lv_price) = CONV ty_amount( '1250.50' ).

DATA(lv_concat) = `SAP ` && `Netweaver ` && `7.52`.   " cocatenation w/ &&

DATA(lv_alpha_in)   = |{ lv_doc_c ALPHA = IN }|.                    " saves '0000000045'
DATA(lv_alpha_out)  = |{ lv_doc_n ALPHA = OUT }|.                   " saves '45'
DATA(lv_padded)     = |{ '45' WIDTH = 6 ALIGN = RIGHT PAD = '0' }|. " saves '000045'
DATA(lv_fmt_num)    = |{ lv_price NUMBER = USER SIGN = LEFTPLUS }|. " saves '+1.250,50'
DATa(lv_fmt_date)   = |Today (ISO): { sy-datum DATE = ISO } / User: { sy-datum DATE = USER }|.

cl_demo_output=>begin_section( '1. String Templates e &&' ).
cl_demo_output=>write( data = lv_concat    name = 'Concatenação (&&)' ).
cl_demo_output=>write( data = lv_alpha_in  name = 'ALPHA = IN (preenche zeros)' ).
cl_demo_output=>write( data = lv_alpha_out name = 'ALPHA = OUT (remove zeros)' ).
cl_demo_output=>write( data = lv_padded    name = 'WIDTH / ALIGN / PAD' ).
cl_demo_output=>write( data = lv_fmt_num   name = 'NUMBER = USER / SIGN' ).
cl_demo_output=>write( data = lv_fmt_date  name = 'DATE = ISO vs USER' ).
cl_demo_output=>display( ).


*----------------------------------------------------------------------*
* 2. String Built-in Functions (0-based) e REGEX
*----------------------------------------------------------------------*
DATA(lv_messy) = |   sap   abap   7.52|.
DATA(lv_email) = |dev.abap@example.pt|.

DATA(lv_clean) = condense( lv_messy ).      " result: 'sap abap 7.52'

DATA(lv_len)  = strlen( lv_clean ).         " string size (13)

DATA(lv_sub)          = substring(          " result: 'abap' (start 4th pos, with 4 chars)
                          val = lv_clean
                          off = 4
                          len = 4 ).

DATA(lv_replaced)     = replace(            " result: 'ABAP'
                          val = lv_clean
                          sub = 'abap'
                          with = 'ABAP'
                          occ = 0 ).

DATA(lv_pos)          = find(               " result: 4 (positioñ, starting at 0)
                          val = lv_clean
                          sub = 'ABAP'
                          case = abap_false ).

DATA(lv_email_user)   = substring_before(   " result: 'dev.abap'
                          val = lv_email
                          sub = '@' ).

DATA(lv_email_dom)    = substring_after(    " result: 'example.pt'
                          val = lv_email
                          sub = '@' ).

DATA(lv_valid_email)  = xsdbool(
                          matches(
                            val = lv_email
                            regex = '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' ) ).

cl_demo_output=>begin_section( '2. Funções Built-in de Strings' ).
cl_demo_output=>write( data = lv_clean       name = 'condense( )' ).
cl_demo_output=>write( data = lv_len         name = 'strlen( )' ).
cl_demo_output=>write( data = lv_sub         name = 'substring( off=4 len=4 )' ).
cl_demo_output=>write( data = lv_replaced    name = 'replace( occ=0 -> todas )' ).
cl_demo_output=>write( data = lv_pos         name = 'find( case-insensitive )' ).
cl_demo_output=>write( data = lv_email_user  name = 'substring_before @' ).
cl_demo_output=>write( data = lv_email_dom   name = 'substring_after @' ).
cl_demo_output=>write( data = lv_valid_email name = 'matches( regex ) via xsdbool' ).


*----------------------------------------------------------------------*
* 3. SPLIT e concat_lines_of
*----------------------------------------------------------------------*
DATA(lv_csv) = |PT;EUR;4500000001;Released|.

SPLIT lv_csv AT ';' INTO  DATA(lv_country)    " divides a string into individual variables
                          DATA(lv_curr)
                          DATA(lv_ord)
                          DATA(lv_stat).

SPLIT lv_csv AT ';' INTO TABLE DATA(lt_cols). " divides a string w/ ';' separator

DATA(lv_rebuilt) = concat_lines_of(           " builds a string from a table w/ '/' separator
                    table = lt_cols
                    sep   = | / | ).          " result: 'PT / EUR / 4500000001 / Released'

cl_demo_output=>begin_section( '3. SPLIT e concat_lines_of' ).
cl_demo_output=>write( data = lt_cols    name = 'SPLIT INTO TABLE' ).
cl_demo_output=>write( data = lv_rebuilt name = 'concat_lines_of( )' ).


*----------------------------------------------------------------------*
* 4. Dates (TYPE d) and Timestamps (UTC + Time Zone)
*----------------------------------------------------------------------*
DATA(lv_today)  = sy-datum.
DATA(lv_plus30) = CONV d( lv_today + 30 ).                  " w/out CONV, inferes a TYPE i
DATA(lv_diff)   = lv_plus30 - lv_today.                     " result: 30 (TYPPE i)

DATA(lv_first_of_month) = CONV d( |{ lv_today(6) }01| ).      " result: 1 (today's date (day part))
DATA(lv_end_prev_month) = CONV d( lv_first_of_month - 1 ).  " result: 28, 29, 30 or 31

DATA lv_ts TYPE timestamp.                                  " format yyyymmddhhmmss in UTC
GET TIME STAMP FIELD lv_ts.                                 " result: current time and date

DATA(lv_ts_plus2h) = cl_abap_tstmp=>add(                   " add seconds (60 based)
                        tstmp = lv_ts                        " base for calculation
                        secs = 7200 ).                       " amount added (2h)

DATA(lv_tz) = COND timezone(
                WHEN sy-zonlo IS NOT INITIAL
                THEN sy-zonlo
                ELSE 'UTC' ).

CONVERT TIME STAMP lv_ts TIME ZONE lv_tz                    " converts time to another timezone
  INTO DATE DATA(lv_loc_date) TIME DATA(lv_loc_time).       " splits date/time into variables


DATA(lv_ts_iso) = |{ lv_ts TIMESTAMP = ISO }|.              " converts timestamp to ISO format

cl_demo_output=>begin_section( '4. Datas e Timestamps' ).
cl_demo_output=>write( data = lv_plus30         name = 'Hoje + 30 dias' ).
cl_demo_output=>write( data = lv_diff           name = 'Diferença em dias' ).
cl_demo_output=>write( data = lv_end_prev_month name = 'Último dia do mês anterior' ).
cl_demo_output=>write( data = lv_ts_iso         name = 'Timestamp UTC (ISO)' ).
cl_demo_output=>write( data = lv_ts_plus2h      name = 'Timestamp + 2h (cl_abap_tstmp)' ).
cl_demo_output=>write( data = lv_loc_date       name = |Data convertida ({ lv_tz })| ).
cl_demo_output=>write( data = lv_loc_time       name = |Hora convertida ({ lv_tz })| ).
cl_demo_output=>display( ).
