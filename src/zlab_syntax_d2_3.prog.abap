*&---------------------------------------------------------------------*
*& Report ZLAB_SYNTAX_D2_3
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT ZLAB_SYNTAX_D2_3.

*----------------------------------------------------------------------*
* 1. VALUE & BASE (Structures, Tables e LINES OF)
*----------------------------------------------------------------------*

TYPES:
  ty_cat TYPE c LENGTH 10,

  BEGIN OF ty_item,
    prod_id   TYPE n LENGTH 6,
    name      TYPE string,
    category  TYPE ty_cat,
    price    TYPE p LENGTH 8 DECIMALS 2,
    stock     TYPE i,
    END OF ty_item,

  tt_items TYPE STANDARD TABLE OF ty_item
    WITH EMPTY KEY
    WITH NON-UNIQUE SORTED KEY by_cat COMPONENTS category.

DATA(ls_orig) = VALUE ty_item(
  prod_id = '10' name = 'Switch 24P' category = 'NETWORK' price = '300.00' stock = 10
).

" BASE - on strcture, copies the unchanged and overrides the new provided values
DATA(ls_mod) = VALUE ty_item( BASE ls_orig price = '350.00' stock = 25 ).

DATA(lt_items) = VALUE tt_items(
  ( ls_orig )
  ( prod_id = '20' name = 'Rack Server' category = 'SERVER'  price = '2000.00' stock = 4 )
  ( prod_id = '30' name = 'NVMe Array'  category = 'STORAGE' price = '800.00'  stock = 7 )
).


" BASE - on tables, adds lines w/out overwriting the existing data (w/out BASE table would be wiped)
lt_items = VALUE #(
  BASE lt_items
  ( prod_id = '40' name = 'Core Router' category = 'NETWORK' price = '1200.00' stock = 3 )
 ).


" LINES - copies a slice from other table
DATA(lt_top2) = VALUE tt_items(
  ( LINES OF lt_items FROM 1 TO 2 )
).

cl_demo_output=>begin_section( '1. VALUE, BASE e LINES OF' ).
cl_demo_output=>write( data = ls_mod   name = 'Estrutura com BASE (price/stock alterados)' ).
cl_demo_output=>write( data = lt_items name = 'Tabela com BASE (+ linha 40)' ).
cl_demo_output=>write( data = lt_top2  name = 'LINES OF FROM 1 TO 2' ).


*----------------------------------------------------------------------*
* 2. CORRESPONDING (MAPPING, EXCEPT e BASE)
*----------------------------------------------------------------------*
TYPES:
  BEGIN OF ty_dto,
    item_code   TYPE n LENGTH 6,
    name        TYPE string,
    category    TYPE ty_cat,
    unit_price  TYPE p LENGTH 8 DECIMALS 2,
    note        TYPE string,
    END OF ty_dto,

  tt_dto TYPE STANDARD TABLE OF ty_dto WITH EMPTY KEY.

" MAPPING - destiny = orig~in
" EXCEPT - skip field
DATA(ls_dto_new) = CORRESPONDING ty_dto( lt_items[ 1 ]
  MAPPING item_code   = prod_id
          unit_price  = price
  EXCEPT  category
 ).


DATA(ls_dto_keep) = VALUE ty_dto( note = 'Perserved text using BASE' ).
ls_dto_keep = CORRESPONDING #(
  BASE ( ls_dto_keep ) lt_items[ 2 ]  " in CORRESPONDING, BASE requires () -> BASE ( <target> )
  MAPPING item_code   = prod_id
          unit_price  = price
).

DATA(lt_dtos) = CORRESPONDING tt_dto( lt_items  " can map full internal tables on one go
MAPPING item_code   = prod_id
        unit_price  = price
).

cl_demo_output=>begin_section( '2. CORRESPONDING (MAPPING / EXCEPT / BASE)' ).
cl_demo_output=>write( data = ls_dto_new  name = 'Estrutura com MAPPING e EXCEPT category' ).
cl_demo_output=>write( data = ls_dto_keep name = 'BASE ( ) preserva campo note' ).
cl_demo_output=>write( data = lt_dtos     name = 'Mapeamento direto de tabela inteira' ).


*----------------------------------------------------------------------*
* 3. FOR dentro de VALUE (Tabelas + WHERE + LET e Iteração Condicional)
*----------------------------------------------------------------------*
" table iteration w/ WHERE, index and aux variable LET
DATA(lt_discounted) = VALUE tt_items(
  FOR ls_it IN lt_items INDEX INTO lv_idx WHERE ( price >= 500 )
  LET lv_new_price = CONV ty_item-price( ls_it-price * '0.90' ) IN
  ( prod_id   = ls_it-prod_id
    name      = |#{ lv_idx } { ls_it-name } (-10%)|
    category  = ls_it-category
    price     = lv_new_price
    stock     = ls_it-stock )
).

" conditional iteration (sequence w/out origin table)
TYPES tt_int TYPE STANDARD TABLE OF i WITH EMPTY KEY.
DATA(lt_steps) = VALUE tt_int(
  FOR lv_i = 10 THEN lv_i + 10 UNTIL lv_i > 50 ( lv_i )
).
cl_demo_output=>begin_section( '3. Iterações FOR dentro de VALUE' ).
cl_demo_output=>write( data = lt_discounted name = 'FOR IN ... WHERE (price >= 500) + LET' ).
cl_demo_output=>write( data = lt_steps      name = 'FOR condicional (10 a 50, passo 10)' ).


*----------------------------------------------------------------------*
* 4. FILTER #( ): Valor Único vs Tabela de Filtro (IN / EXCEPT IN)
*----------------------------------------------------------------------*
" single value - source table needs a SORTED/HASHED key (primary or secondary)
DATA(lt_servers) = FILTER tt_items(
  lt_items USING KEY by_cat WHERE category = CONV ty_cat( 'SERVER' )
).

" filtering table - filter table must be sorted/hashed
TYPES tt_cat_filter TYPE SORTED TABLE OF ty_cat WITH UNIQUE KEY table_line.
DATA(lt_wanted) = VALUE tt_cat_filter( ( CONV #( 'SERVER' ) ) ( CONV #( 'STORAGE' ) ) ).

DATA(lt_in_filter) = FILTER tt_items(
  lt_items IN lt_wanted WHERE category = table_line
).

DATA(lt_except_filter) = FILTER tt_items(
  lt_items EXCEPT IN lt_wanted WHERE category = table_line
).

cl_demo_output=>begin_section( '4. FILTER (USING KEY / IN / EXCEPT IN)' ).
cl_demo_output=>write( data = lt_servers       name = 'FILTER valor único (SERVER via by_cat)' ).
cl_demo_output=>write( data = lt_in_filter     name = 'FILTER IN (SERVER ou STORAGE)' ).
cl_demo_output=>write( data = lt_except_filter name = 'FILTER EXCEPT IN (tudo exceto SERVER/STORAGE)' ).
cl_demo_output=>display( ).
