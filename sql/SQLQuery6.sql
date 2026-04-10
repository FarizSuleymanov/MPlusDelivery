USE [MikroDB_V15_09]
GO

/****** Object:  StoredProcedure [dbo].[sp_MPlusDeliveryInsertReturnInvoiceLine]    Script Date: 24.06.2025 14:59:50 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO






create procedure [dbo].[sp_MPlusDeliveryInsertReturnInvoiceLine]
 @FicheSeries  nvarchar(6)
,@FicheNumber  int
,@LineNo  int
,@ClientCode  nvarchar(50) 
,@ItemCode  nvarchar(50)
,@DeliveredAmount  float 
,@LineTotal  float 
,@DriverReturnWarehouse  int
,@OrderRecNo int 
as 
Begin

if (@DeliveredAmount>0)
Begin

INSERT INTO [dbo].[STOK_HAREKETLERI]
([sth_RECid_DBCno]
,[sth_RECid_RECno]
,[sth_SpecRECno]
,[sth_iptal]
,[sth_fileid]
,[sth_hidden]
,[sth_kilitli]
,[sth_degisti]
,[sth_checksum]
,[sth_create_user]
,[sth_create_date]
,[sth_lastup_user]
,[sth_lastup_date]
,[sth_special1]
,[sth_special2]
,[sth_special3]
,[sth_firmano]
,[sth_subeno]
,[sth_tarih]
,[sth_tip]
,[sth_cins]
,[sth_normal_iade]
,[sth_evraktip]
,[sth_evrakno_seri]
,[sth_evrakno_sira]
,[sth_satirno]
,[sth_belge_no]
,[sth_belge_tarih]
,[sth_stok_kod]
,[sth_isk_mas1]
,[sth_isk_mas2]
,[sth_isk_mas3]
,[sth_isk_mas4]
,[sth_isk_mas5]
,[sth_isk_mas6]
,[sth_isk_mas7]
,[sth_isk_mas8]
,[sth_isk_mas9]
,[sth_isk_mas10]
,[sth_sat_iskmas1]
,[sth_sat_iskmas2]
,[sth_sat_iskmas3]
,[sth_sat_iskmas4]
,[sth_sat_iskmas5]
,[sth_sat_iskmas6]
,[sth_sat_iskmas7]
,[sth_sat_iskmas8]
,[sth_sat_iskmas9]
,[sth_sat_iskmas10]
,[sth_pos_satis]
,[sth_promosyon_fl]
,[sth_cari_cinsi]
,[sth_cari_kodu]
,[sth_cari_grup_no]
,[sth_isemri_gider_kodu]
,[sth_plasiyer_kodu]
,[sth_har_doviz_cinsi]
,[sth_har_doviz_kuru]
,[sth_alt_doviz_kuru]
,[sth_stok_doviz_cinsi]
,[sth_stok_doviz_kuru]
,[sth_miktar]
,[sth_miktar2]
,[sth_birim_pntr]
,[sth_tutar]
,[sth_iskonto1]
,[sth_iskonto2]
,[sth_iskonto3]
,[sth_iskonto4]
,[sth_iskonto5]
,[sth_iskonto6]
,[sth_masraf1]
,[sth_masraf2]
,[sth_masraf3]
,[sth_masraf4]
,[sth_vergi_pntr]
,[sth_vergi]
,[sth_masraf_vergi_pntr]
,[sth_masraf_vergi]
,[sth_netagirlik]
,[sth_odeme_op]
,[sth_aciklama]
,[sth_sip_recid_dbcno]
,[sth_sip_recid_recno]
,[sth_fat_recid_dbcno]
,[sth_fat_recid_recno]
,[sth_giris_depo_no]
,[sth_cikis_depo_no]
,[sth_malkbl_sevk_tarihi]
,[sth_cari_srm_merkezi]
,[sth_stok_srm_merkezi]
,[sth_fis_tarihi]
,[sth_fis_sirano]
,[sth_vergisiz_fl]
,[sth_maliyet_ana]
,[sth_maliyet_alternatif]
,[sth_maliyet_orjinal]
,[sth_adres_no]
,[sth_parti_kodu]
,[sth_lot_no]
,[sth_kons_recid_dbcno]
,[sth_kons_recid_recno]
,[sth_proje_kodu]
,[sth_exim_kodu]
,[sth_otv_pntr]
,[sth_otv_vergi]
,[sth_brutagirlik]
,[sth_disticaret_turu]
,[sth_otvtutari]
,[sth_otvvergisiz_fl]
,[sth_oiv_pntr]
,[sth_oiv_vergi]
,[sth_oivvergisiz_fl]
,[sth_fiyat_liste_no]
,[sth_oivtutari]
,[sth_Tevkifat_turu]
,[sth_nakliyedeposu]
,[sth_nakliyedurumu]
,[sth_yetkili_recid_dbcno]
,[sth_yetkili_recid_recno]
,[sth_taxfree_fl]
,[sth_ilave_edilecek_kdv])
VALUES
(0 --<sth_RECid_DBCno, smallint,>
,0 --<sth_RECid_RECno, int,>
,0 --<sth_SpecRECno, int,>
,0 --<sth_iptal, bit,>
,16 --<sth_fileid, smallint,>
,0 --<sth_hidden, bit,>
,0 --<sth_kilitli, bit,>
,0 --<sth_degisti, bit,>
,0 --<sth_checksum, int,>
,1 --<sth_create_user, smallint,>
,getdate() --<sth_create_date, datetime,>
,1 --<sth_lastup_user, smallint,>
,getdate() --<sth_lastup_date, datetime,>
,'' --<sth_special1, nvarchar(4),>
,'' --<sth_special2, nvarchar(4),>
,'' --<sth_special3, nvarchar(4),>
,0 --<sth_firmano, int,>
,0 --<sth_subeno, int,>
,cast(GETDATE() as date) --<sth_tarih, datetime,>
,0 --<sth_tip, tinyint,>
,0 --<sth_cins, tinyint,>
,1 --<sth_normal_iade, tinyint,>
,13 --<sth_evraktip, tinyint,>
,@FicheSeries --<sth_evrakno_seri, [dbo].[nvarchar_evrakseri],>
,@FicheNumber --<sth_evrakno_sira, int,>
,@LineNo --<sth_satirno, int,>
,'' --<sth_belge_no, [dbo].[nvarchar_belgeno],>
,cast(GETDATE() as date) --<sth_belge_tarih, datetime,>
,@ItemCode --<sth_stok_kod, nvarchar(25),>
,0 --<sth_isk_mas1, tinyint,>
,1 --<sth_isk_mas2, tinyint,>
,1 --<sth_isk_mas3, tinyint,>
,1 --<sth_isk_mas4, tinyint,>
,1 --<sth_isk_mas5, tinyint,>
,1 --<sth_isk_mas6, tinyint,>
,1 --<sth_isk_mas7, tinyint,>
,1 --<sth_isk_mas8, tinyint,>
,1 --<sth_isk_mas9, tinyint,>
,1 --<sth_isk_mas10, tinyint,>
,0 --<sth_sat_iskmas1, bit,>
,0 --<sth_sat_iskmas2, bit,>
,0 --<sth_sat_iskmas3, bit,>
,0 --<sth_sat_iskmas4, bit,>
,0 --<sth_sat_iskmas5, bit,>
,0 --<sth_sat_iskmas6, bit,>
,0 --<sth_sat_iskmas7, bit,>
,0 --<sth_sat_iskmas8, bit,>
,0 --<sth_sat_iskmas9, bit,>
,0 --<sth_sat_iskmas10, bit,>
,0 --<sth_pos_satis, bit,>
,0 --<sth_promosyon_fl, bit,>
,0 --<sth_cari_cinsi, tinyint,>
,@ClientCode --<sth_cari_kodu, nvarchar(25),>
,0 --<sth_cari_grup_no, tinyint,>
,'' --<sth_isemri_gider_kodu, nvarchar(25),>
,'' --<sth_plasiyer_kodu, nvarchar(25),>
,0 --<sth_har_doviz_cinsi, tinyint,>
,1 --<sth_har_doviz_kuru, float,>
,1 --<sth_alt_doviz_kuru, float,>
,0 --<sth_stok_doviz_cinsi, tinyint,>
,1 --<sth_stok_doviz_kuru, float,>
,@DeliveredAmount --<sth_miktar, float,>
,0 --<sth_miktar2, float,>
,1 --<sth_birim_pntr, tinyint,>
,@LineTotal --<sth_tutar, float,>
,0 --<sth_iskonto1, float,>
,0 --<sth_iskonto2, float,>
,0 --<sth_iskonto3, float,>
,0 --<sth_iskonto4, float,>
,0 --<sth_iskonto5, float,>
,0 --<sth_iskonto6, float,>
,0 --<sth_masraf1, float,>
,0 --<sth_masraf2, float,>
,0 --<sth_masraf3, float,>
,0 --<sth_masraf4, float,>
,1 --<sth_vergi_pntr, tinyint,>
,0 --<sth_vergi, float,>
,0 --<sth_masraf_vergi_pntr, tinyint,>
,0 --<sth_masraf_vergi, float,>
,0 --<sth_netagirlik, float,>
,0 --<sth_odeme_op, int,>
,'' --<sth_aciklama, nvarchar(50),>
,0 --<sth_sip_recid_dbcno, smallint,>
,0 --<sth_sip_recid_recno, int,>
,0 --<sth_fat_recid_dbcno, smallint,>
,0 --<sth_fat_recid_recno, int,>
,@DriverReturnWarehouse --<sth_giris_depo_no, int,>
,@DriverReturnWarehouse --<sth_cikis_depo_no, int,>
,cast(GETDATE() as date) --<sth_malkbl_sevk_tarihi, datetime,>
,'' --<sth_cari_srm_merkezi, nvarchar(25),>
,'' --<sth_stok_srm_merkezi, nvarchar(25),>
,cast(GETDATE() as date) --<sth_fis_tarihi, datetime,>
,0 --<sth_fis_sirano, int,>
,0 --<sth_vergisiz_fl, bit,>
,0 --<sth_maliyet_ana, float,>
,0 --<sth_maliyet_alternatif, float,>
,0 --<sth_maliyet_orjinal, float,>
,1 --<sth_adres_no, int,>
,'' --<sth_parti_kodu, nvarchar(25),>
,0 --<sth_lot_no, int,>
,0 --<sth_kons_recid_dbcno, smallint,>
,0 --<sth_kons_recid_recno, int,>
,'IDAREETME' --<sth_proje_kodu, nvarchar(25),>
,'' --<sth_exim_kodu, nvarchar(25),>
,0 --<sth_otv_pntr, tinyint,>
,0 --<sth_otv_vergi, float,>
,0 --<sth_brutagirlik, float,>
,0 --<sth_disticaret_turu, tinyint,>
,0 --<sth_otvtutari, float,>
,0 --<sth_otvvergisiz_fl, bit,>
,0 --<sth_oiv_pntr, tinyint,>
,0 --<sth_oiv_vergi, float,>
,0 --<sth_oivvergisiz_fl, bit,>
,1 --<sth_fiyat_liste_no, int,>
,0 --<sth_oivtutari, float,>
,0 --<sth_Tevkifat_turu, tinyint,>
,0 --<sth_nakliyedeposu, int,>
,0 --<sth_nakliyedurumu, tinyint,>f
,0 --<sth_yetkili_recid_dbcno, smallint,>
,0 --<sth_yetkili_recid_recno, int,>
,0 --<sth_taxfree_fl, bit,>
,0 --<sth_ilave_edilecek_kdv, float,>

)
 update [dbo].[STOK_HAREKETLERI] set sth_RECid_RECno=sth_RECno where sth_RECid_RECno=0

 
 if @OrderRecNo>0 
 Begin
 declare @sthek_related_RECno int =(select top 1 sth_RECno from STOK_HAREKETLERI where sth_normal_iade=1 and sth_evraktip =13 and  sth_evrakno_seri=@FicheSeries and sth_evrakno_sira=@FicheNumber and sth_satirno=@LineNo)
 INSERT INTO [dbo].[STOK_HAREKETLERI_EK]
           ([sthek_RECid_DBCno]
           ,[sthek_RECid_RECno]
           ,[sthek_SpecRECno]
           ,[sthek_iptal]
           ,[sthek_fileid]
           ,[sthek_hidden]
           ,[sthek_kilitli]
           ,[sthek_degisti]
           ,[sthek_checksum]
           ,[sthek_create_user]
           ,[sthek_create_date]
           ,[sthek_lastup_user]
           ,[sthek_lastup_date]
           ,[sthek_special1]
           ,[sthek_special2]
           ,[sthek_special3]
           ,[sthek_related_DBCno]
           ,[sthek_related_RECno]
           ,[sth_subesip_recid_dbcno]
           ,[sth_subesip_recid_recno]
           ,[sth_bkm_recid_dbcno]
           ,[sth_bkm_recid_recno]
           ,[sth_karsikons_recid_dbcno]
           ,[sth_karsikons_recid_recno]
           ,[sth_rez_recid_dbcno]
           ,[sth_rez_recid_recno]
           ,[sth_optamam_recid_dbcno]
           ,[sth_optamam_recid_recno]
           ,[sth_iadeTlp_recid_dbcno]
           ,[sth_iadeTlp_recid_recno]
           ,[sth_HalSatisRecid_dbcno]
           ,[sth_HalSatisRecid_recno]
           ,[sth_ciroprim_dbcno]
           ,[sth_ciroprim_recno]
           ,[sth_iade_evrak_seri]
           ,[sth_iade_evrak_sira]
           ,[sth_yat_tes_kodu]
           ,[sth_ihracat_kredi_kodu]
           ,[sth_diib_belge_no]
           ,[sth_diib_satir_no]
           ,[sth_mensey_ulke_tipi]
           ,[sth_mensey_ulke_kodu]
           ,[sth_halrehmiktari]
           ,[sth_halrehfiyati]
           ,[sth_halsandikmiktari]
           ,[sth_halsandikfiyati]
           ,[sth_halsandikkdvtutari]
           ,[sth_HalKomisyonuKdv]
           ,[sth_HalRusum]
           ,[sth_satistipi]
           ,[sth_vardiya_tarihi]
           ,[sth_vardiya_no]
           ,[sth_direkt_iscilik_1]
           ,[sth_direkt_iscilik_2]
           ,[sth_direkt_iscilik_3]
           ,[sth_direkt_iscilik_4]
           ,[sth_direkt_iscilik_5]
           ,[sth_genel_uretim_1]
           ,[sth_genel_uretim_2]
           ,[sth_genel_uretim_3]
           ,[sth_genel_uretim_4]
           ,[sth_genel_uretim_5]
           ,[sth_fis_tarihi2]
           ,[sth_fis_sirano2]
           ,[sth_fiyfark_esas_evrak_seri]
           ,[sth_fiyfark_esas_evrak_sira]
           ,[sth_fiyfark_esas_satir_no]
           ,[sth_istisna]
           ,[sth_otv_tevkifat_turu]
           ,[sth_otv_tevkifat_tutari]
           ,[sth_servishar_recid_dbcno]
           ,[sth_servishar_recid_recno]
          -- ,[sth_bakimsarf_recid_dbcno]
           --,[sth_bakimsarf_recid_recno]
		   )
     VALUES
           (0--<sthek_RECid_DBCno, smallint,>
           ,0--<sthek_RECid_RECno, int,>
           ,0--<sthek_SpecRECno, int,>
           ,0--<sthek_iptal, bit,>
           ,590--<sthek_fileid, smallint,>
           ,0--<sthek_hidden, bit,>
           ,0--<sthek_kilitli, bit,>
           ,0--<sthek_degisti, bit,>
           ,0--<sthek_checksum, int,>
           ,1--<sthek_create_user, smallint,>
           ,getdate()--<sthek_create_date, datetime,>
           ,1--<sthek_lastup_user, smallint,>
           ,getdate()--<sthek_lastup_date, datetime,>
           ,''--<sthek_special1, nvarchar(4),>
           ,''--<sthek_special2, nvarchar(4),>
           ,''--<sthek_special3, nvarchar(4),>
           ,0--<sthek_related_DBCno, smallint,>
           ,@sthek_related_RECno--<sthek_related_RECno, int,>
           ,0--<sth_subesip_recid_dbcno, smallint,>
           ,0--<sth_subesip_recid_recno, int,>
           ,0--<sth_bkm_recid_dbcno, smallint,>
           ,0--<sth_bkm_recid_recno, int,>
           ,0--<sth_karsikons_recid_dbcno, smallint,>
           ,0--<sth_karsikons_recid_recno, int,>
           ,0--<sth_rez_recid_dbcno, smallint,>
           ,0--<sth_rez_recid_recno, int,>
           ,0--<sth_optamam_recid_dbcno, smallint,>
           ,0--<sth_optamam_recid_recno, int,>
           ,0--<sth_iadeTlp_recid_dbcno, smallint,>
           ,@OrderRecNo--<sth_iadeTlp_recid_recno, int,>
           ,0--<sth_HalSatisRecid_dbcno, smallint,>
           ,0--<sth_HalSatisRecid_recno, int,>
           ,0--<sth_ciroprim_dbcno, smallint,>
           ,0--<sth_ciroprim_recno, int,>
           ,''--<sth_iade_evrak_seri, [dbo].[nvarchar_evrakseri],>
           ,0--<sth_iade_evrak_sira, int,>
           ,''--<sth_yat_tes_kodu, nvarchar(25),>
           ,''--<sth_ihracat_kredi_kodu, nvarchar(4),>
           ,''--<sth_diib_belge_no, nvarchar(25),>
           ,0--<sth_diib_satir_no, tinyint,>
           ,0--<sth_mensey_ulke_tipi, tinyint,>
           ,''--<sth_mensey_ulke_kodu, nvarchar(4),>
           ,0--<sth_halrehmiktari, float,>
           ,0--<sth_halrehfiyati, float,>
           ,0--<sth_halsandikmiktari, float,>
           ,0--<sth_halsandikfiyati, float,>
           ,0--<sth_halsandikkdvtutari, float,>
           ,0--<sth_HalKomisyonuKdv, float,>
           ,0--<sth_HalRusum, float,>
           ,0--<sth_satistipi, tinyint,>
           ,'18991230'--<sth_vardiya_tarihi, datetime,>
           ,0--<sth_vardiya_no, tinyint,>
           ,0--<sth_direkt_iscilik_1, float,>
           ,0--<sth_direkt_iscilik_2, float,>
           ,0--<sth_direkt_iscilik_3, float,>
           ,0--<sth_direkt_iscilik_4, float,>
           ,0--<sth_direkt_iscilik_5, float,>
           ,0--<sth_genel_uretim_1, float,>
           ,0--<sth_genel_uretim_2, float,>
           ,0--<sth_genel_uretim_3, float,>
           ,0--<sth_genel_uretim_4, float,>
           ,0--<sth_genel_uretim_5, float,>
           ,'18991230'--<sth_fis_tarihi2, datetime,>
           ,0--<sth_fis_sirano2, int,>
           ,''--<sth_fiyfark_esas_evrak_seri, [dbo].[nvarchar_evrakseri],>
           ,0--<sth_fiyfark_esas_evrak_sira, int,>
           ,0--<sth_fiyfark_esas_satir_no, int,>
           ,''--<sth_istisna, nvarchar(5),>
           ,0--<sth_otv_tevkifat_turu, tinyint,>
           ,0--<sth_otv_tevkifat_tutari, float,>
           ,0--<sth_servishar_recid_dbcno, smallint,>
           ,0--<sth_servishar_recid_recno, int,>
           --,0--<sth_bakimsarf_recid_dbcno, smallint,>
           --,0--<sth_bakimsarf_recid_recno, int,>
		   )

 update [dbo].[STOK_HAREKETLERI_EK] set sthek_RECid_RECno=sthek_RECno where sthek_RECid_RECno=0
 update IADE_TALEPLERI set itlp_teslim_miktari=itlp_teslim_miktari+@DeliveredAmount  where itlp_RECno=@OrderRecNo
 update IADE_TALEPLERI set itlp_kapat_fl=1 where itlp_RECno=@OrderRecNo and itlp_teslim_miktari>=itlp_miktari

 End
 ENd
End
GO