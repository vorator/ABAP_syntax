*&---------------------------------------------------------------------*
*& Report ZLAB_SYNTAX_D1_2
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT ZLAB_SYNTAX_D1_2.

*----------------------------------------------------------------------*
* 1. Classic Conditions: IF / ELSEIF / BETWEEN e CASE
*----------------------------------------------------------------------*

DATA(lv_score) = 91.
DATA lv_grade TYPE string.

IF lv_score >= 90.
  lv_grade = 'Excellent'.
ELSEIF lv_score BETWEEN 70 AND 89.
  lv_grade = 'Good'.
ELSEIF lv_score IS INITIAL.
  lv_grade = 'No evaluation'.
ELSE.
  lv_grade = 'Insufficent'.
ENDIF.


DATA(lv_status) = 'C'.
DATA lv_status_txt TYPE string.

CASE lv_status.
  WHEN 'N'.
    lv_status_txt = 'New order'.
  WHEN 'R' OR 'A'.
    lv_status_txt = 'Free / Approved'.
  WHEN 'C'.
    lv_status_txt = 'Cancelled'.
  WHEN OTHERS.
    lv_status_txt = 'Unknown'.
ENDCASE.

cl_demo_output=>begin_section( '1. IF / ELSEIF / CASE' ).
cl_demo_output=>write( data = lv_grade      name = 'Classificação (IF / BETWEEN)' ).
cl_demo_output=>write( data = lv_status_txt name = 'Estado (CASE com OR)' ).


*----------------------------------------------------------------------*
* 2. Classic cyles: DO, WHILE, sy-index, CHECK, CONTINUE e EXIT
*----------------------------------------------------------------------*
DATA lv_do_trace TYPE string.

DO 10 TIMES.
  CHECK sy-index MOD 2 = 0.   " checks for pair number, if not, jumps to next iteration

  IF sy-index = 6.
    CONTINUE.                 " continues to next iteration -> 7
  ENDIF.

  IF sy-index = 8.
    EXIT.                     " exits the DO cicle
  ENDIF.

  lv_do_trace = |{ lv_do_trace } { sy-index } |.
ENDDO.


DATA: lv_counter  TYPE i VALUE 0,
      lv_sum      TYPE i VALUE 0.

WHILE lv_counter < 5.
  lv_counter  = lv_counter + 1.
  lv_sum      = lv_sum + lv_counter.
ENDWHILE.

cl_demo_output=>begin_section( '2. Ciclos (DO / WHILE / CHECK / CONTINUE / EXIT)' ).
cl_demo_output=>write( data = lv_do_trace name = 'DO 10 TIMES (pares, sem 6, para no 8)' ).
cl_demo_output=>write( data = lv_sum      name = 'WHILE (soma 1..5)' ).


*----------------------------------------------------------------------*
* 3. Modern Expressions: COND #( ), LET ... IN e SWITCH #( )
*----------------------------------------------------------------------*
TYPES ty_amount TYPE p LENGTH 8 DECIMALS 2.
DATA(lv_order_val) = CONV ty_amount( '1250.00' ).

DATA(lv_tier) = COND string(                                  " COND replaces IF/ELSEIF as inline expression
  LET lv_disc = CONV ty_amount( lv_order_val * 10 / 100 ) IN  " LET creates local variables for the expression
  WHEN lv_order_val >= 1000
    THEN  |VIP (10% discount: { lv_disc }EUR)|
  WHEN lv_order_val >= 500
    THEN  |Standard (free delivery)|
  ELSE    |Base| ).


DATA lv_action TYPE string.
lv_action = SWITCH #( lv_status               " SWITCH replaces CASE and # inferes the type (lv_status (string))
  WHEN 'N'        THEN  'Waiting approval'
  WHEN 'R' OR 'A' THEN 'Ready for invoicing'
  WHEN 'C'        THEN 'Blocked (Cancelled)'
  ELSE                 'Unknown' ).

DATA(lv_num) = 100.
DATA(lv_den) = 1.
DATA lv_div_result TYPE string.

TRY. DATA(lv_ratio) = COND i(                 " COND and SWITCH may treat exceptions with THROW
  WHEN lv_den <> 0 THEN lv_num / lv_den
  ELSE THROW cx_sy_zerodivide( ) ).
  lv_div_result = |Result: { lv_ratio }|.
  CATCH cx_sy_zerodivide INTO DATA(lx_div).
    lv_div_result = |Exception caught @ CON: { lx_div->get_text( ) }|.
ENDTRY.

cl_demo_output=>begin_section( '3. Expressões Modernas (COND / LET / SWITCH / THROW)' ).
cl_demo_output=>write( data = lv_tier       name = 'COND com LET ... IN' ).
cl_demo_output=>write( data = lv_action     name = 'SWITCH #( ) com OR' ).
cl_demo_output=>write( data = lv_div_result name = 'COND com THROW' ).
cl_demo_output=>display( ).
