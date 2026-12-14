*&---------------------------------------------------------------------*
*& Report ZLAB_SYNTAX_D2_1
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT ZLAB_SYNTAX_D2_1.

*----------------------------------------------------------------------*
* 1. 3 Table types definition + secundary key
*----------------------------------------------------------------------*
TYPES:
  BEGIN OF ty_product,                      " structure definition
    prod_id   TYPE n LENGTH 6,
    category  TYPE c LENGTH 15,
    price     TYPE p LENGTH 8 DECIMALS 2,
    END OF ty_product.

TYPES:
  tt_std    TYPE STANDARD TABLE OF ty_product WITH EMPTY KEY,           " standard table type w/ strcture
  tt_sorted TYPE SORTED   TABLE OF ty_product WITH UNIQUE KEY prod_id,  " sorted table type w/ strcture
  tt_hashed TYPE HASHED   TABLE OF ty_product                           " hashed table type w/ strcture
    WITH UNIQUE KEY prod_id
    WITH NON-UNIQUE SORTED KEY by_cat COMPONENTS category.

DATA:
  lt_std    TYPE tt_std,      " standard table varible w/ strcture
  lt_sorted TYPE tt_sorted,   " sorted table variable w/ strcture
  lt_hashed TYPE tt_hashed.   " hashed table variable w/ strcture


*----------------------------------------------------------------------*
* 2. Insertion (APPEND vs INSERT) and Duplicate behaviour
*----------------------------------------------------------------------*
DATA(ls_p1) = VALUE ty_product( prod_id = '30' category = 'NETWORK' price = '250.00' ).
DATA(ls_p2) = VALUE ty_product( prod_id = '10' category = 'SERVER'  price = '1800.00' ).
DATA(ls_p3) = VALUE ty_product( prod_id = '20' category = 'STORAGE' price = '620.00' ).

APPEND ls_p1 TO lt_std.             " on standard table, insertion order is kept
APPEND ls_p2 TO lt_std.
APPEND ls_p3 TO lt_std.

INSERT ls_p1 INTO TABLE lt_sorted.  " on sorted table, orders by defined field - use INSERT... INTO TABLE
INSERT ls_p2 INTO TABLE lt_sorted.
INSERT ls_p3 INTO TABLE lt_sorted.

INSERT ls_p1 INTO TABLE lt_hashed.  " on hashed table, no linear index - use INSERT... INTO TABLE
INSERT ls_p2 INTO TABLE lt_hashed.
INSERT ls_p3 INTO TABLE lt_hashed.
INSERT ls_p2 INTO TABLE lt_hashed.  " on unique table, ignores the duplicted record (sy-subrc = 4)
DATA(lv_dup_rc) = sy-subrc.

cl_demo_output=>begin_section( '1. Ordem de Inserção e Chave Única' ).
cl_demo_output=>write( data = lt_std    name = 'STANDARD (ordem de chegada: 30, 10, 20)' ).
cl_demo_output=>write( data = lt_sorted name = 'SORTED (auto-ordenada: 10, 20, 30)' ).
cl_demo_output=>write( data = lt_hashed name = 'HASHED (2nd ls_p2 ignored)' ).
cl_demo_output=>write( data = lv_dup_rc name = 'INSERT duplicado em HASHED -> sy-subrc' ).


*----------------------------------------------------------------------*
* 3. Secundary Key (USING KEY) in HASHED Tables
*----------------------------------------------------------------------*
DATA lt_servers TYPE tt_std.

LOOP AT lt_hashed INTO DATA(ls_srv)
  USING KEY by_cat WHERE category = 'SERVER'. " uses the secondary key as startpoint, limiting the loop
    APPEND ls_srv TO lt_servers.
ENDLOOP.

cl_demo_output=>begin_section( '2. Leitura com Chave Secundária (USING KEY)' ).
cl_demo_output=>write( data = lt_servers name = 'Filtro por categoria SERVER via by_cat' ).


*----------------------------------------------------------------------*
* 4. In Memory Real  Benchmark: O(N) vs O(log N) vs O(1)
*----------------------------------------------------------------------*
CLEAR: lt_std, lt_sorted, lt_hashed.

DATA(lv_unit_price) = CONV ty_product-price( '1.50' ).

DO 20000 TIMES.
  DATA(ls_gen) = VALUE ty_product(
    prod_id   = sy-index
    category  = SWITCH #( sy-index MOD 3
                  WHEN 0 THEN 'SERVER'
                  WHEN 1 THEN 'NETWORK'
                  ELSE        'STORAGE' )
    price     = sy-index * lv_unit_price  ).

  APPEND ls_gen TO lt_std.
  INSERT ls_gen INTO TABLE lt_sorted.
  INSERT ls_gen INTO TABLE lt_hashed.
ENDDO.

DATA: lv_target TYPE ty_product-prod_id VALUE '19500',
      lv_t1     TYPE i,
      lv_t2     TYPE i.

" standard (w/out ordering) -> linear search O(N)
GET RUN TIME FIELD lv_t1.
DO 20000 TIMES.
  READ TABLE lt_std WITH KEY prod_id = lv_target TRANSPORTING NO FIELDS.
ENDDO.
GET RUN TIME FIELD lv_t2.
DATA(lv_us_std_lin) = lv_t2 - lv_t1.

" standard (w/ ordering) -> binary search O(log N)
SORT lt_std BY prod_id.
GET RUN TIME FIELD lv_t1.
DO 20000 TIMES.
  READ TABLE lt_std WITH KEY prod_id = lv_target BINARY SEARCH TRANSPORTING NO FIELDS.
ENDDO.
GET RUN TIME FIELD lv_t2.
DATA(lv_us_std_bin) = lv_t2 - lv_t1.

" sorted (automatic) w/ table key -> O(log N)
GET RUN TIME FIELD lv_t1.
DO 20000 TIMES.
  READ TABLE lt_sorted WITH TABLE KEY prod_id = lv_target TRANSPORTING NO FIELDS.
ENDDO.
GET RUN TIME FIELD lv_t2.
DATA(lv_us_sorted) = lv_t2 - lv_t1.

" hashed w/ table key -> constant O(1)
GET RUN TIME FIELD lv_t1.
DO 20000 TIMES.
  READ TABLE lt_hashed WITH TABLE KEY prod_id = lv_target TRANSPORTING NO FIELDS.
ENDDO.
GET RUN TIME FIELD lv_t2.
DATA(lv_us_hashed) = lv_t2 - lv_t1.

cl_demo_output=>begin_section( '3. Benchmark: 500 pesquisas em 20.000 linhas (microssegundos)' ).
cl_demo_output=>write( data = lv_us_std_lin name = 'STANDARD Linear O(N) [us]' ).
cl_demo_output=>write( data = lv_us_std_bin name = 'STANDARD + BINARY SEARCH O(log N) [us]' ).
cl_demo_output=>write( data = lv_us_sorted  name = 'SORTED Table Key O(log N) [us]' ).
cl_demo_output=>write( data = lv_us_hashed  name = 'HASHED Table Key O(1) [us]' ).
cl_demo_output=>display( ).
