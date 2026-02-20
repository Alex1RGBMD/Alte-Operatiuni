PROCEDURE set_forms_grupaj(pNrdoc NUMBER) IS
    vMarket     NUMBER;
    vFurnizor   NUMBER;
    vCOD_GR_MAG NUMBER;
    vCOD_GR_LOG NUMBER;
    vDatas      DATE := SYSDATE;
    l_markets   SYS.ODCINUMBERLIST;
BEGIN
    SELECT CODMAG, CLIENTID, COD_GR_MAG, COD_GR_LOG
      INTO vMarket, vFurnizor, vCOD_GR_MAG, vCOD_GR_LOG
      FROM MARKET.VYLIN_MAG_SPEC
     WHERE SPEC_ID = pNrdoc;

    -- Prioritate 1: magazin explicit pe document.
    IF vMarket IS NOT NULL THEN
        l_markets := SYS.ODCINUMBERLIST(vMarket);

    -- Prioritate 2: grupul de magazine, doar daca magazinul explicit nu exista.
    ELSIF vCOD_GR_MAG IS NOT NULL THEN
        SELECT d.mag
          BULK COLLECT INTO l_markets
          FROM YVMS_GRP_MAG2 m
          JOIN YVMS_GRP_MAG2_D d ON d.id = m.id
         WHERE vDatas BETWEEN m.datastart AND m.dataend
           AND m.dep = vCOD_GR_MAG;

    -- Prioritate 3: ylin_vspec_cant.
    ELSE
        SELECT DISTINCT dep
          BULK COLLECT INTO l_markets
          FROM ylin_vspec_cant
         WHERE spec_id = pNrdoc;

        -- Prioritate 4 (fallback final): nomenclatorul de market-uri active.
        IF l_markets.COUNT = 0 THEN
            SELECT cod
              BULK COLLECT INTO l_markets
              FROM tms_univers
             WHERE tip = 'O'
               AND gr1 = 'I'
               AND gr2 = 'M'
               AND isarhiv IS NULL
               AND denumirea LIKE 'MARKET%';
        END IF;
    END IF;

    FOR i IN 1 .. l_markets.COUNT LOOP
        UPDATE v_prod_act_mag_p
           SET GR_SC_COMANDA = vCOD_GR_LOG
         WHERE cod_furnizor = vFurnizor
           AND cod_market   = l_markets(i)
           AND cod_product IN (
                SELECT cod
                  FROM V_YLIN_SPEC_ATRIB
                 WHERE SPEC_ID = pNrdoc
           );
    END LOOP;
END set_forms_grupaj;
