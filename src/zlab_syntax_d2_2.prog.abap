*&---------------------------------------------------------------------*
*& Report ZLAB_SYNTAX_D2_2
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT ZLAB_SYNTAX_D2_2.

*----------------------------------------------------------------------*
* 1. Classic READ TABLE vs Table Expressions ( lt[ ... ] )
*----------------------------------------------------------------------*
TYPES:
  BEGIN OF ty_item,
    prod_id   TYPE n LENGTH 6,
    name      TYPE string,
    category  TYPE c LENGTH 10,
    price     TYPE p LENGTH 8 DECIMALS 2,
    stock     TYPE i,
    END OF ty_item,

  tt_items TYPE STANDARD TABLE OF ty_item
    WITH EMPTY KEY
    WITH NON-UNIQUE SORTED KEY by_cat COMPONENTS category.

DATA(lt_items) = VALUE tt_items(
  ( prod_id = '10' name = 'Switch 24P'  category = 'NETWORK' price = '300.00'  stock = 10 )
  ( prod_id = '20' name = 'Rack Server' category = 'SERVER'  price = '2000.00' stock = 4  )
  ( prod_id = '30' name = 'NVMe Array'  category = 'STORAGE' price = '800.00'  stock = 7  )
).


" classic reading (no exception on fail)
READ TABLE lt_items INTO DATA(ls_clasic) WITH KEY prod_id = '20'.
DATA(lv_classic_rc) = sy-subrc.

" modern reading
DATA(ls_first) = lt_items[ 1 ].                                                   " by index
DATA(lv_price_20) = lt_items[ prod_id = '20' ]-price.                             " by free key swipe
DATA(lv_srv_name) = lt_items[ KEY by_cat COMPONENTS category = 'SERVER' ]-name.   " by secondary key

" table expression reading
DATA lv_err_msg TYPE string.    " failed reading throws 'CX_SY_ITAB_LINE_NOT_FOUND'
TRY.
  DATA(ls_boom) = lt_items[ prod_id = '999' ].
  CATCH CX_SY_ITAB_LINE_NOT_FOUND into DATA(lx_not_found).
    lv_err_msg = lx_not_found->get_text( ).
ENDTRY.

cl_demo_output=>begin_section( '1. READ TABLE vs Table Expressions' ).
cl_demo_output=>write( data = lv_classic_rc name = 'READ TABLE clássico -> sy-subrc' ).
cl_demo_output=>write( data = ls_first      name = 'lt_items[ 1 ] (por índice)' ).
cl_demo_output=>write( data = lv_price_20   name = 'lt_items[ prod_id = 20 ]-price' ).
cl_demo_output=>write( data = lv_srv_name   name = 'Leitura por chave secundária (by_cat)' ).
cl_demo_output=>write( data = lv_err_msg    name = 'Chave inexistente -> Exceção' ).
cl_demo_output=>display( ).


*----------------------------------------------------------------------*
* 2. Secured Readings: OPTIONAL, DEFAULT, line_exists, line_index, ASSIGN
*----------------------------------------------------------------------*
" OPTIONAL -> returns empty if not found
DATA(ls_opt) = VALUE ty_item( lt_items[ prod_id = '999' ] OPTIONAL ).

" DEFAULT -> returns a template
DATA(ls_fallback) = VALUE ty_item( prod_id = '0' name = 'Unknown product' price = '0.00' ).
DATA(ls_def)      = VALUE ty_item( lt_items[ prod_id = '999' ] DEFAULT ls_fallback ).

" buil-in verification functions (xsdbool, line_index)
DATA(lv_exists) = xsdbool( line_exists( lt_items[ prod_id = '30' ] ) ). " returns: 'X'/' ' (found/~found)
DATA(lv_idx_30) = line_index( lt_items[ prod_id = '30' ] ).             " returns: 3 (index of 1st match)
DATA(lv_idx_no) = line_index( lt_items[ prod_id = '999' ] ).            " returns 0 (not found)

" ASSIGN -> w/ table expression (no dump) -> tests sy-subrc / IS ASSIGNED
ASSIGN lt_items[ prod_id = '999' ] TO FIELD-SYMBOL(<fs_missing>).
DATA(lv_is_assigned) = xsdbool( <fs_missing> IS ASSIGNED ).       " returns: true/false

cl_demo_output=>begin_section( '2. Leituras Seguras (sem TRY/CATCH)' ).
cl_demo_output=>write( data = ls_opt         name = 'VALUE ...( ... OPTIONAL )' ).
cl_demo_output=>write( data = ls_def         name = 'VALUE ...( ... DEFAULT )' ).
cl_demo_output=>write( data = lv_exists      name = 'line_exists( 30 )' ).
cl_demo_output=>write( data = lv_idx_30      name = 'line_index( 30 ) -> posição' ).
cl_demo_output=>write( data = lv_idx_no      name = 'line_index( 999 ) -> 0' ).
cl_demo_output=>write( data = lv_is_assigned name = 'ASSIGN falhado -> IS ASSIGNED' ).


*----------------------------------------------------------------------*
* 3. Changes in LOOP: INTO vs ASSIGNING vs REFERENCE INTO
*----------------------------------------------------------------------*
" INTO -> works in a local copy (does not change the "main" table)
LOOP AT lt_items INTO DATA(ls_copy).
  ls_copy-stock = '999'.                          " only ls_copy has the value '999'
ENDLOOP.


" ASSIGNING -> direct pointer to memory (no copies)
LOOP AT lt_items ASSIGNING FIELD-SYMBOL(<fs_item>).
  <fs_item>-price = <fs_item>-price * '1.10'.       " main table direct assignment (+10%)
ENDLOOP.


" REFERENCE INTO -> saves reference (TYPE REF TO ...)
DATA lr_server TYPE REF TO ty_item.               " to later store the address
LOOP AT lt_items REFERENCE INTO DATA(lr_item).
  lr_item->stock = lr_item->stock + 5.            " reference, access is by '->'
  IF lr_item->category = 'SERVER'.
    lr_server = lr_item.                          " will allow modification outside the loop
  ENDIF.
ENDLOOP.

IF lr_server IS BOUND.                            " verifies if a reference (data or obj) variable points to a valid mem address
  lr_server->name = |{ lr_server->name } [VIP]|.  " direct modification
ENDIF.

cl_demo_output=>begin_section( '3. LOOP: INTO vs ASSIGNING vs REFERENCE INTO' ).
cl_demo_output=>write( data = lt_items name = 'A) Após LOOP ... INTO (stock intacto!)' ).
cl_demo_output=>write( data = lt_items name = 'B) Após LOOP ... ASSIGNING (preço +10%)' ).
cl_demo_output=>write( data = lt_items name = 'C) Após REFERENCE INTO (+5 stock e [VIP])' ).
