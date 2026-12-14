*&---------------------------------------------------------------------*
*& Report ZLAB_SYNTAX_D1_1
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT ZLAB_SYNTAX_D1_1.

*----------------------------------------------------------------------*
* 1. TYPES, CONSTANTS, Elementary types and LIKE
*----------------------------------------------------------------------*

TYPES:
  ty_amount TYPE p LENGTH 8 DECIMALS 2,   " p = Packed ( 8 bytes = 2 digits/byte => 0000000000000.00 )
  ty_code   TYPE n LENGTH 6,              " n = Numberix text (NUMC)
  ty_flag   TYPE c LENGTH 1.              " c = Character

CONSTANTS:
  c_vat_rate TYPE p LENGTH 3 DECIMALS 2 VALUE '0.23',

  BEGIN OF cs_defaults,                     " structure of constants
    country   TYPE c LENGTH 2 VALUE 'PT',
    currency  TYPE c LENGTH 3 VALUE 'EUR',
    END OF cs_defaults.

DATA:
      lv_int    TYPE i          VALUE 42,           " integer datatype (initialized with non-default value)
      lv_amount TYPE ty_amount  VALUE '150.50',     " built datatype (initialized)
      lv_code   TYPE ty_code    VALUE '45',         " NUMC -> 000045
      lv_date   TYPE d          VALUE '20261210',   " date datatype (yyyymmdd)
      lv_time   TYPE t          VALUE '183000',     " time datatype (hhmmss)
      lv_str    TYPE string     VALUE 'ABAP 7.52',  " string datatype
      lv_total  LIKE lv_amount.                     " inherits the same datatype.

lv_total = lv_amount * ( 1 + c_vat_rate ).

cl_demo_output=>begin_section( '1. Tipos Elementares, CONSTANTS e LIKE' ).
cl_demo_output=>write( data = lv_code     name = 'NUMC (zeros à esquerda)' ).
cl_demo_output=>write( data = lv_date     name = 'DATE (YYYYMMDD)' ).
cl_demo_output=>write( data = lv_total    name = 'Total com IVA (LIKE)' ).
cl_demo_output=>write( data = cs_defaults name = 'Constante Estruturada' ).


*----------------------------------------------------------------------*
* 2. Estruturas: Aninhada vs INCLUDE TYPE
*----------------------------------------------------------------------*

TYPES:                          " multiple structure declaration
  BEGIN OF ty_audit,              " structure datatype
    created_by  TYPE syuname,       " username datetype (session user)
    created_on  TYPE datum,         " date datatype
  END OF ty_audit,

  BEGIN OF ty_address,
    city    TYPE c LENGTH 20,
    country TYPE c LENGTH 2,
  END OF ty_address.

TYPES BEGIN OF ty_partner.      " single structure declaration
TYPES id      TYPE ty_code.
TYPES name    TYPE string.
TYPES address TYPE ty_address.    " sub-structure
  INCLUDE     TYPE ty_audit.      " sub-structure (root promotion, direct access)
TYPES END OF ty_partner.

DATA ls_partner TYPE ty_partner.  " structured variable creation
  ls_partner-id               = '7'.          " access strcture field
  ls_partner-name             = 'Tech Labs'.
  ls_partner-address-city     = 'Lisbon'.     " access sub-structure field (w/out root promotion)
  ls_partner-address-country  = 'PT'.
  ls_partner-created_by       = sy-uname.     " assign session user (root promotion w/out structure name)
  ls_partner-created_on       = sy-datum.     " assign session timestamp root promotion w/out structure name)

cl_demo_output=>begin_section( '2. Estruturas (Aninhada vs INCLUDE TYPE)' ).
cl_demo_output=>write( data = ls_partner name = 'Estrutura Partner' ).


*----------------------------------------------------------------------*
* 3. Declarações Inline: DATA(...)
*----------------------------------------------------------------------*

DATA(lv_inline_int) = 100.            " infered as type i
DATA(lv_inline_c)   = 'fixed text'.   " simples ' -> type c LENGHT n
DATA(lv_inline_str) = `Dynamic text`. " crases -> type string
DATA(lv_calc)       = lv_amount * 2.  " infered as type p (same as lv_amount datatype)


*----------------------------------------------------------------------*
* 4. Conversões: CONV (permissivo) vs EXACT (sem perda de dados)
*----------------------------------------------------------------------*

DATA(lv_dec)        = CONV ty_amount('12.75').  " new variable assigned with refered datatype (p LENGHT 8 DECIMALS 2) (value passed)
DATA(lv_dec_whole)  = CONV ty_amount('12.00').
DATA(lv_rounded)    = CONV i( lv_dec ).         " silent rounding (packed -> integer) (12.75 -> 13)

DATA lv_target_str TYPE string.
lv_target_str = CONV #( lv_int ).               " # operator inferes datatype (int ->  string)

DATA lv_target_int TYPE i.
lv_target_int = EXACT #( lv_dec_whole ).        " conversion w/out loss (12.00 -> 12 - 0.00 loss)

DATA: lv_err_round  TYPE string,
      lv_err_date   TYPE string,
      lv_chk_date   TYPE d.

TRY.
  lv_target_int = EXACT #( lv_dec ).            " conversion w/ loss (12.75 -> 13 - 0.25 inaccuracy) -> fires exception
  CATCH cx_sy_conversion_data_loss INTO DATA(lx_round).
    lv_err_round = lx_round->get_text( ).
ENDTRY.

TRY.
  lv_chk_date = EXACT #( '20260230' ).       " 30 of february - invalid date ->  -> fires exception
  CATCH cx_sy_conversion_error INTO DATA(lx_date).
    lv_err_date = lx_date->get_text( ).
ENDTRY.

cl_demo_output=>begin_section( '4. Conversões (CONV vs EXACT)' ).
cl_demo_output=>write( data = lv_rounded    name = 'CONV i( 12.75 ) -> Arredonda' ).
cl_demo_output=>write( data = lv_target_str name = 'CONV #( 42 ) -> String' ).
cl_demo_output=>write( data = lv_target_int name = 'EXACT #( 12.00 ) -> OK' ).
cl_demo_output=>write( data = lv_err_round  name = 'EXACT #( 12.75 ) -> Erro' ).
cl_demo_output=>write( data = lv_err_date   name = 'EXACT #( 20260230 ) -> Erro' ).

cl_demo_output=>display( ).
