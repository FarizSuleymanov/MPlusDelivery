USE [MikroDB_V15_02]
GO
/****** Object:  StoredProcedure [dbo].[sp_MPlusDeliveryUpdateDeleteLine]    Script Date: 24.09.2024 19:43:11 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER procedure [dbo].[sp_MPlusDeliveryUpdateDeleteLine]
 @MikroHeaderRecNo int
,@MikroSeries nvarchar(6)
,@FicheSeries nvarchar(6)
,@FicheNumber int 
,@TransferNumber int 
,@LineNo int
,@ItemCode nvarchar(25)
,@Amount float 
,@DeliveredAmount float 
,@DriverWarehouse int
as 
Begin   

if @DeliveredAmount<@Amount
Begin
Declare @TransferAmount float=@Amount-@DeliveredAmount;
Declare @WarehouseOut int =(select top 1  sth_cikis_depo_no from STOK_HAREKETLERI	where sth_tip=1 
			and sth_evraktip=1 
			and sth_evrakno_seri=@FicheSeries
			and sth_evrakno_sira=@FicheNumber
			and sth_satirno=@LineNo
			and sth_stok_kod=@ItemCode)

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
,cast(getdate() as date) --<sth_tarih, datetime,>
,2 --<sth_tip, tinyint,>
,6 --<sth_cins, tinyint,>
,0 --<sth_normal_iade, tinyint,>
,2 --<sth_evraktip, tinyint,>
,@MikroSeries --<sth_evrakno_seri, [dbo].[nvarchar_evrakseri],>
,@TransferNumber --<sth_evrakno_sira, int,>
,@LineNo --<sth_satirno, int,>
,@FicheSeries+cast(@FicheNumber as varchar) --<sth_belge_no, [dbo].[nvarchar_belgeno],>
,cast(getdate() as date) --<sth_belge_tarih, datetime,>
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
,'' --<sth_cari_kodu, nvarchar(25),>
,0 --<sth_cari_grup_no, tinyint,>
,'' --<sth_isemri_gider_kodu, nvarchar(25),>
,'' --<sth_plasiyer_kodu, nvarchar(25),>
,0 --<sth_har_doviz_cinsi, tinyint,>
,1 --<sth_har_doviz_kuru, float,>
,1.7 --<sth_alt_doviz_kuru, float,>
,0 --<sth_stok_doviz_cinsi, tinyint,>
,1 --<sth_stok_doviz_kuru, float,>
,@TransferAmount --<sth_miktar, float,>
,0 --<sth_miktar2, float,>
,1 --<sth_birim_pntr, tinyint,>
,0 --<sth_tutar, float,>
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
,@DriverWarehouse --<sth_giris_depo_no, int,>
,@WarehouseOut --<sth_cikis_depo_no, int,>
,cast(getdate() as date) --<sth_malkbl_sevk_tarihi, datetime,>
,'' --<sth_cari_srm_merkezi, nvarchar(25),>
,'' --<sth_stok_srm_merkezi, nvarchar(25),>
,cast(getdate() as date) --<sth_fis_tarihi, datetime,>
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
,'' --<sth_proje_kodu, nvarchar(25),>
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
End



if @DeliveredAmount=0
	   Begin
		   delete from STOK_HAREKETLERI
		   where sth_tip=1 
			and sth_evraktip=1 
			and sth_evrakno_seri=@FicheSeries
			and sth_evrakno_sira=@FicheNumber
			and sth_satirno=@LineNo
			and sth_stok_kod=@ItemCode
	   End
	   else
	   Begin			
			declare @Cofficient float =@DeliveredAmount/@Amount;

			update  STOK_HAREKETLERI 
			set 
			 sth_fat_recid_recno  =@MikroHeaderRecNo
			,sth_miktar				=sth_miktar				*@Cofficient
			,sth_miktar2			=sth_miktar2			*@Cofficient
			,sth_tutar				=sth_tutar				*@Cofficient
			,sth_iskonto1			=sth_iskonto1			*@Cofficient
			,sth_iskonto2			=sth_iskonto2			*@Cofficient
			,sth_iskonto3			=sth_iskonto3			*@Cofficient
			,sth_iskonto4			=sth_iskonto4			*@Cofficient
			,sth_iskonto5			=sth_iskonto5			*@Cofficient
			,sth_iskonto6			=sth_iskonto6			*@Cofficient
			,sth_masraf1			=sth_masraf1			*@Cofficient
			,sth_masraf2			=sth_masraf2			*@Cofficient
			,sth_masraf3			=sth_masraf3			*@Cofficient
			,sth_masraf4			=sth_masraf4			*@Cofficient
			,sth_vergi				=sth_vergi				*@Cofficient
			,sth_masraf_vergi		=sth_masraf_vergi		*@Cofficient
			,sth_netagirlik			=sth_netagirlik			*@Cofficient
			,sth_maliyet_ana		=sth_maliyet_ana		*@Cofficient
			,sth_maliyet_orjinal	=sth_maliyet_orjinal	*@Cofficient
			,sth_maliyet_alternatif	=sth_maliyet_alternatif	*@Cofficient
			,sth_otv_vergi			=sth_otv_vergi			*@Cofficient
			,sth_otvtutari			=sth_otvtutari			*@Cofficient
			,sth_brutagirlik		=sth_brutagirlik		*@Cofficient
			where sth_tip=1 
			and sth_evraktip=1 
			and sth_evrakno_seri=@FicheSeries
			and sth_evrakno_sira=@FicheNumber
			and sth_satirno=@LineNo
			and sth_stok_kod=@ItemCode
	End
End