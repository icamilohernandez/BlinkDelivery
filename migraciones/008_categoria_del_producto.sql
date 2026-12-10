-- 008: categoría opcional del producto. Los productos existentes quedan sin categoría.

alter table producto
    add column id_categoria integer
    constraint producto_en_categoria
    references categoria (id_categoria) on delete set null;
