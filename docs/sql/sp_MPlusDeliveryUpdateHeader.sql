USE [MikroDB_V15_02]
GO

/****** Object:  StoredProcedure [dbo].[sp_MPlusDeliveryUpdateHeader]    Script Date: 26.08.2024 08:15:10 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

Alter procedure [dbo].[sp_MPlusDeliveryUpdateHeader]
@MikroHeaderRecNo int 
as 
Begin
update cha
set 
 cha.cha_projekodu    =sth.cha_projekodu  
,cha.cha_satici_kodu  =sth.cha_satici_kodu
,cha.cha_meblag		  =sth.cha_meblag		
,cha.cha_aratoplam	  =sth.cha_aratoplam	
,cha.cha_ft_iskonto1  =sth.cha_ft_iskonto1
,cha.cha_ft_iskonto2  =sth.cha_ft_iskonto2
,cha.cha_ft_iskonto3  =sth.cha_ft_iskonto3
,cha.cha_ft_iskonto4  =sth.cha_ft_iskonto4
,cha.cha_ft_iskonto5  =sth.cha_ft_iskonto5
,cha.cha_ft_iskonto6  =sth.cha_ft_iskonto6
,cha.cha_vergi1		  =sth.cha_vergi1		
,cha.cha_vergi2		  =sth.cha_vergi2		
,cha.cha_vergi3		  =sth.cha_vergi3		
,cha.cha_vergi4		  =sth.cha_vergi4		
,cha.cha_vergi5		  =sth.cha_vergi5		
,cha.cha_vergi6		  =sth.cha_vergi6		
,cha.cha_vergi7		  =sth.cha_vergi7		
,cha.cha_vergi8		  =sth.cha_vergi8		
,cha.cha_vergi9		  =sth.cha_vergi9		
,cha.cha_vergi10	  =sth.cha_vergi10	
,cha_belge_no         =sth.cha_belge_no
from CARI_HESAP_HAREKETLERI cha
inner join (select 
 max(sth_proje_kodu) cha_projekodu
,max(sth_plasiyer_kodu) cha_satici_kodu
,sum(sth_tutar-sth_iskonto1-sth_iskonto2-sth_iskonto3-sth_iskonto4-sth_iskonto5-sth_iskonto6+sth_vergi)cha_meblag
,sum(sth_tutar) cha_aratoplam
,sum(sth_iskonto1) cha_ft_iskonto1
,sum(sth_iskonto2) cha_ft_iskonto2
,sum(sth_iskonto3) cha_ft_iskonto3
,sum(sth_iskonto4) cha_ft_iskonto4
,sum(sth_iskonto5) cha_ft_iskonto5
,sum(sth_iskonto6) cha_ft_iskonto6
,isnull(sum(case when sth_vergi_pntr=1 then sth_vergi end ),0) cha_vergi1
,isnull(sum(case when sth_vergi_pntr=2 then sth_vergi end ),0) cha_vergi2
,isnull(sum(case when sth_vergi_pntr=3 then sth_vergi end ),0) cha_vergi3
,isnull(sum(case when sth_vergi_pntr=4 then sth_vergi end ),0) cha_vergi4
,isnull(sum(case when sth_vergi_pntr=5 then sth_vergi end ),0) cha_vergi5
,isnull(sum(case when sth_vergi_pntr=6 then sth_vergi end ),0) cha_vergi6
,isnull(sum(case when sth_vergi_pntr=7 then sth_vergi end ),0) cha_vergi7
,isnull(sum(case when sth_vergi_pntr=8 then sth_vergi end ),0) cha_vergi8
,isnull(sum(case when sth_vergi_pntr=9 then sth_vergi end ),0) cha_vergi9
,isnull(sum(case when sth_vergi_pntr=10 then sth_vergi end ),0) cha_vergi10
,case when isnull(max(sth_aciklama),'')<>'' then left(max(sth_aciklama),20) else sth_evrakno_seri+' '+cast(sth_evrakno_sira as varchar) end as cha_belge_no
,sth_fat_recid_recno cha_RECno
from STOK_HAREKETLERI 
where sth_fat_recid_recno=@MikroHeaderRecNo
group by sth_fat_recid_recno,sth_evrakno_seri,sth_evrakno_sira) sth
on sth.cha_RECno=cha.cha_RECno
where cha.cha_RECno=@MikroHeaderRecNo
End
GO


