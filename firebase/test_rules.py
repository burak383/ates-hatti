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
    if actor: url+="&auth="+actor[1]
    status,_=http(url,method,data)
    assert status in ([200] if allow else [401,403]),(method,path.split("/")[0],status,allow)
    count+=1

a,b,c=user(),user(),user()
sv={".sv":"timestamp"}
for actor in (a,b,c):
    check(actor,"PUT","players/"+actor[0],{"name":"Test","at":sv})
check(None,"GET","players/"+a[0],allow=False)
check(a,"GET","players",allow=False)
check(c,"PUT","players/"+a[0],{"name":"Fake","at":sv},False)
room=str(secrets.randbelow(900000)+100000)
p="rooms/"+room
check(a,"PUT",p,{"host":a[0],"at":sv})
check(b,"PUT",p,{"host":b[0],"at":sv},False)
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
check(c,"DELETE",p,allow=False)
check(a,"DELETE",p)
check(b,"DELETE",invite)
check(b,"PUT","blocks/"+b[0]+"/"+a[0],True)
check(a,"PUT","requests/"+b[0]+"/"+a[0],sv,False)
check(c,"GET","blocks/"+b[0],allow=False)
check(a,"PUT",p,{"host":a[0],"at":sv})
check(b,"PUT",p+"/guest",b[0],False)
check(a,"PUT","public/"+room,{"at":sv,"name":"Test","level":1})
check(b,"GET","public",allow=False)
check(c,"DELETE","public/"+room,allow=False)
check(a,"DELETE","public/"+room)
check(a,"DELETE",p)
key=secrets.token_hex(4).upper()
check(a,"PUT","codes/"+key,a[0])
check(b,"PUT","codes/"+key,b[0],False)
print("RULES OK",count)
