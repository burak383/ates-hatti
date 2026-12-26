# Integration checks against the Firebase Local Emulator Suite only.
import json, urllib.request as req, urllib.error, secrets
def http(url,verb,data=None):
    body=json.dumps(data).encode() if data is not None else None
    try:
        with req.urlopen(req.Request(url,body,{"Content-Type":"application/json"},method=verb),timeout=8) as r:
            return r.status,json.load(r)
    except urllib.error.HTTPError as e:
        return e.code,None

def user():
    status,u=http("http://127.0.0.1:19099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo","POST",{"returnSecureToken":True})
    assert status==200
    return u["localId"],u["idToken"]

count=0
def check(actor,method,path,data=None,allow=True):
    global count
    url="http://127.0.0.1:19000/"+path+".json?ns=demo-ates830-default-rtdb"
    if actor=="yonetici": url+="&access_token=owner"
    elif actor: url+="&auth="+actor[1]
    status,_=http(url,method,data)
    assert status in ([200] if allow else [401,403]),(method,path.split("/")[0],status,allow)
    count+=1

a,b,c=user(),user(),user()
sv={".sv":"timestamp"}
def oda(actor,code,allow=True,**ek):      # oda ve sahiplik kaydı birlikte yazılır
    check(actor,"PATCH","",{"owner/"+actor[0]:code,"rooms/"+code:{"host":actor[0],"at":sv},**ek},allow)
for actor in (a,b,c):
    check(actor,"PUT","players/"+actor[0],{"name":"Test","at":sv})
check(None,"GET","players/"+a[0],allow=False)
check(a,"GET","players",allow=False)
check(c,"PUT","players/"+a[0],{"name":"Fake","at":sv},False)
room=str(secrets.randbelow(900000)+100000)
p="rooms/"+room
check(a,"PUT",p,{"host":a[0],"at":sv},False)
oda(a,room)
oda(b,room,False)
# Hesap başına tek oda: ikincisi için ilki silinmeli
ikinci=str(int(room)%900000+100000)
oda(a,ikinci,False)
check(a,"PUT","owner/"+a[0],ikinci,False)
check(a,"DELETE","owner/"+a[0],allow=False)
check(b,"GET","owner/"+a[0],allow=False)
oda(a,ikinci,**{"rooms/"+room:None})
check(a,"PUT",p,{"host":a[0],"at":sv},False)
oda(a,room,**{"rooms/"+ikinci:None})
# Süresi dolan odayı başkası alırsa eski sahibi yenisini kurabilir
oda(c,ikinci)
check("yonetici","PUT","rooms/"+ikinci+"/at",0)
oda(b,ikinci)
check(c,"DELETE","rooms/"+ikinci,allow=False)
ucuncu=str(int(ikinci)%900000+100000)
oda(c,ucuncu)
check(c,"DELETE","rooms/"+ucuncu)
check(b,"DELETE","rooms/"+ikinci)
check(c,"GET",p,allow=False)
check(a,"GET","rooms",allow=False)
invite="invites/"+b[0]+"/"+a[0]
check(a,"PUT",invite,room,False)
for x,y in ((a,b),(b,a)):
    check(x,"PUT","links/"+x[0]+"/"+y[0],True)
check(a,"PUT",invite,room)
check(c,"GET",invite,allow=False)
check(c,"PUT",invite,room,False)
check(b,"PUT",p+"/guest",b[0])
check(c,"PUT",p+"/guest",c[0],False)
check(b,"PUT",p+"/offer","fake",False)
check(c,"PUT",p+"/ticket","a"*64,False)
check(a,"PUT",p+"/ticket","a"*64)
check(c,"GET",p+"/ticket",allow=False)
check(a,"PUT",p+"/offer","sdp")
check(c,"GET",p+"/offer",allow=False)
check(b,"GET",p+"/offer")
check(b,"PUT",p+"/answer","reply")
check(b,"PUT",p+"/answer","overwrite",False)
# Kopan oyunda yeni bağlantı tanımı: ev sahibi yineler, konuk bir kez cevaplar
yeni={"no":1,"offer":"sdp2"}
check(b,"PUT",p+"/yeni",yeni,False)
check(c,"PUT",p+"/yeni",yeni,False)
check(b,"PUT",p+"/yeni/answer","erken",False)
check(a,"PUT",p+"/yeni",yeni)
check(c,"GET",p+"/yeni",allow=False)
check(c,"PUT",p+"/yeni/answer","fake",False)
check(a,"PUT",p+"/yeni/answer","fake",False)
check(a,"PUT",p+"/yeni",{**yeni,"answer":"fake"},False)
check(b,"PUT",p+"/yeni/answer","reply2")
check(b,"PUT",p+"/yeni/answer","overwrite",False)
check(a,"PUT",p+"/yeni",{"no":2,"offer":"x"*24001},False)
check(a,"PUT",p+"/yeni",{"no":2,"offer":"sdp3"})
check("yonetici","PUT",p+"/at",0)
check(a,"PUT",p+"/yeni",{"no":3,"offer":"sdp4"},False)
check(c,"DELETE",p,allow=False)
check(a,"DELETE",p)
check(b,"DELETE",invite)
check(b,"PUT","blocks/"+b[0]+"/"+a[0],True)
check(a,"PUT","requests/"+b[0]+"/"+a[0],sv,False)
check(c,"GET","blocks/"+b[0],allow=False)
oda(a,room)
check(b,"PUT",p+"/guest",b[0],False)
check(a,"PUT","public/"+room,{"at":sv,"name":"Test","level":1})
check(b,"GET","public",allow=False)
check(c,"DELETE","public/"+room,allow=False)
check(a,"DELETE","public/"+room)
check(a,"DELETE",p)
# Hesap başına tek arkadaş kodu
key,yeni=secrets.token_hex(4).upper(),secrets.token_hex(4).upper()
def kod(actor,k,allow=True,**ek):
    check(actor,"PATCH","",{"codes/"+k:actor[0],"players/"+actor[0]:{"name":"Test","at":sv,"code":k},**ek},allow)
check(a,"PUT","codes/"+key,a[0],False)
kod(a,key)
kod(b,key,False)
check(a,"PUT","codes/"+yeni,a[0],False)
kod(a,yeni,False)
check(a,"PUT","players/"+a[0],{"name":"Test","at":sv},False)
check(a,"PUT","players/"+a[0],{"name":"Test","at":sv,"code":key})
check(a,"DELETE","players/"+a[0],allow=False)
check(a,"PATCH","",{"players/"+a[0]:None,"codes/"+key:None})
kod(a,yeni)
# Lobi: herkes kendini yazar, son 30 kişi okunur
check(a,"PUT","lobi/"+a[0],{"name":"Test","avatar":2,"at":sv})
check(b,"PUT","lobi/"+a[0],{"name":"Sahte","avatar":2,"at":sv},False)
check(b,"PUT","lobi/"+b[0],{"name":"Test","avatar":9,"at":sv},False)
check(b,"PUT","lobi/"+b[0],{"name":"Test","avatar":1,"at":5},False)
check(b,"PUT","lobi/"+b[0],{"name":"x"*17,"avatar":1,"at":sv},False)
check(b,"GET","lobi",allow=False)
check(None,"GET","lobi",allow=False)
check(b,"DELETE","lobi/"+a[0],allow=False)
check(a,"DELETE","lobi/"+a[0])
print("RULES OK",count)
