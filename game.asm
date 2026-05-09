include irvine32.inc
includelib kernel32.lib

; Windows API Definition
Beep PROTO :DWORD, :DWORD 

black           equ 0
blue            equ 1
green           equ 2
cyan            equ 3
red             equ 4
magenta         equ 5
brown           equ 6
lightgray       equ 7
gray            equ 8
lightblue       equ 9
lightgreen      equ 10
lightcyan       equ 11
lightred        equ 12
lightmagenta    equ 13
yellow          equ 14
white           equ 15

box_h           equ 205
box_v           equ 186
box_tl          equ 201
box_tr          equ 187
box_bl          equ 200
box_br          equ 188
block           equ 219

menu_top        equ 7
menu_left       equ 18
menu_width      equ 44
menu_height     equ 10 
menu_text_col   equ menu_left + 4
menu_title_row  equ menu_top + 1
menu_opt1_row   equ menu_top + 3
menu_opt2_row   equ menu_top + 4
menu_opt3_row   equ menu_top + 5
menu_opt4_row   equ menu_top + 6
menu_prompt_row equ menu_top + 8

state_menu          equ 0
state_mode_select   equ 8 
state_level_select  equ 1
state_highscore     equ 4
state_conti         equ 2
state_exit          equ 5
state_begun         equ 6
state_car_select    equ 7
state_gameover      equ 9
state_victory       equ 10

.data
grid byte 84*30 dup('0') 
endgame byte 0
row dd 30
col dd 84
carx db 42        
cary db 27        
ingrid byte 0
carcolour byte 0
score dd 0
haspassenger byte 0 

npccount        equ 4
npcx            byte 5, 80, 10, 75   
npcy            byte 6, 12, 18, 24   
npcdir          byte 0, 1, 0, 1      
lastnpcmove     dword 0
npcmovedelay    dword 150            
minnpcdelay     dword 30             

targetindex     dword 0 
gamemode        byte 0  
gameactive      byte 0  

passengersdelivered dword 0
starttime           dword 0
timelimit           dword 60000 

appstate        dword state_menu
inputchar       byte  ?
levelnumber     byte  ?
playernamelen   dword ?
playername      byte 32 dup('0')

filename        byte "highscores.txt",0
filehandle      handle ?
filebuffer      byte 5000 dup(0)
buffersize      dword ?
strsep          byte " - ", 0
strnewline      byte 0dh, 0ah, 0 
numbuffer       byte 16 dup(0)   

txttitlemain    byte "RUSH HOUR",0
txtsubtitle     byte "ARCADE TRAFFIC CHALLENGE",0
txtmenutitle    byte "MAIN MENU",0
txtopt1         byte "[ 1 ]  START GAME",0
txtopt2         byte "[ 2 ]  CONTINUE GAME",0
txtopt3         byte "[ 3 ]  HIGH SCORES",0
txtopt4         byte "[ 4 ]  EXIT",0
txtprompt       byte "SELECT OPTION >> ",0
txterrcontinue  byte "NO ACTIVE GAME!",0

modetitle       byte "SELECT GAME MODE",0
modeopt1        byte "[ 1 ]  CAREER (Deliver 5)",0
modeopt2        byte "[ 2 ]  TIME ATTACK (60s)",0
modeopt3        byte "[ 3 ]  ENDLESS",0
modeopt4        byte "[ 4 ]  BACK",0

gameovertitle   byte "GAME OVER",0
victorytitle    byte "MISSION COMPLETE!",0
victorymsg      byte "You delivered 5 passengers safely!",0
txtfinalscore   byte "FINAL SCORE: ",0
txtpresskey     byte "PRESS ANY KEY TO RETURN TO MENU",0
txtsaving       byte "SAVING SCORE...",0

lvltitle        byte "SELECT LEVEL",0
lvlopt1         byte "[ 1 ]  EASY",0
lvlopt2         byte "[ 2 ]  MEDIUM",0
lvlopt3         byte "[ 3 ]  HARD",0
lvlopt4         byte "[ 4 ]  BACK TO MAIN MENU",0
lvlprompt       byte "SELECT LEVEL (1-4) >> ",0

crtitle         byte "SELECT CAR",0
cropt1          byte "[ 1 ]  BLUE",0   ; Removed (LightBlue)
cropt2          byte "[ 2 ]  YELLOW",0 ; Removed (Yellow)
cropt3          byte "[ 3 ]  GREY",0   ; Removed (Gray)
cropt4          byte "[ 4 ]  BACK TO MAIN MENU",0
crprompt        byte "SELECT CAR (1-4) >> ",0

nametitle       byte "DRIVER REGISTRATION",0
nameinfo        byte "SELECTED LEVEL: ",0
txtentername    byte "ENTER DRIVER NAME: ",0
txtnameerror    byte "NAME CANNOT BE EMPTY! TRY AGAIN.",0

hstitle         byte "RUSH HOUR - TOP SCORES",0
hsnoscores      byte "NO SCORES SAVED YET.",0

footerback      byte "PRESS ANY KEY TO RETURN TO MENU",0

stattitle       byte "GAME STATS", 0
statdriver      byte "DRIVER: ", 0
statscore       byte "SCORE: ", 0
stattime        byte "TIME LEFT: ", 0 
statmodetitle   byte "MODE: ", 0
statmodecareer  byte "CAREER MODE", 0
statmodetime    byte "TIME ATTACK", 0
statmodeendless byte "ENDLESS RUSH", 0

txtspaceprompt  byte ">> PRESS SPACE TO PICK UP <<", 0
txtdropprompt   byte ">> PRESS SPACE TO DROP OFF <<", 0

.code

main proc
    call randomize
    apploop:
    mov eax, appstate
    cmp eax, state_menu
    je menus
    cmp eax, state_mode_select
    je modes
    cmp eax, state_level_select
    je levels
    cmp eax, state_highscore
    je highs
    
    cmp eax, state_conti
    je begin 
    
    cmp eax, state_exit
        je quitapp
    cmp eax, state_begun
        je begin
    cmp eax, state_car_select
        je cars
        
    cmp eax, state_gameover
    je gameoverscreen
    
    cmp eax, state_victory 
    je victoryscreen

    menus: call rendermainmenu
           jmp apploop
    modes: call rendermodeselect
           jmp apploop
    levels: call renderlevelselect
            jmp apploop
    cars: call carselect
          jmp apploop
    highs: call renderhighscores
           jmp apploop
    
    gameoverscreen:
           call rendergameover
           jmp apploop

    victoryscreen:
           call rendervictory
           jmp apploop
           
    begin:
        call creategrid
    activegameloop:
        call updategamelogic
        call updatenpcs 
        
        mov eax, appstate
        cmp eax, state_gameover
        je apploop 
        cmp eax, state_victory 
        je apploop

        call movecar
        
        mov eax, appstate
        cmp eax, state_menu
        je apploop
        
        mov eax, 30
        call delay
        
        jmp activegameloop 
        
quitapp:
    mov eax, black + (white * 16)
    call settextcolor
    call clrscr
    exit
main endp

updatenpcs proc
    call getmseconds
    sub eax, lastnpcmove
    cmp eax, npcmovedelay
    jl skipnpcupdate

    call getmseconds
    mov lastnpcmove, eax

    mov ecx, npccount
    mov esi, 0 

npcloop:
    push ecx
    push esi

    movzx eax, npcy[esi]
    mul col
    movzx ebx, npcx[esi]
    add eax, ebx
    mov edi, eax
    
    mov grid[edi], '0' 
    
    mov dh, npcy[esi]
    mov dl, npcx[esi]
    call gotoxy
    mov eax, white + (white * 16)
    call settextcolor
    mov al, ' '
    call writechar

    cmp npcdir[esi], 0
    je moveright
    jmp moveleft

moveright:
    inc npcx[esi]
    mov al, byte ptr [col]
    dec al
    cmp npcx[esi], al 
    jl checkcollision
    mov npcx[esi], 1  
    jmp checkcollision

moveleft:
    dec npcx[esi]
    cmp npcx[esi], 0  
    jg checkcollision
    mov al, byte ptr [col]
    sub al, 2
    mov npcx[esi], al 
    jmp checkcollision

checkcollision:
    mov al, npcx[esi]
    cmp al, carx
    jne drawnpc
    mov al, npcy[esi]
    cmp al, cary
    jne drawnpc
    
    invoke Beep, 400, 100    
    sub score, 5             
    jns npc_score_ok         
    mov score, 0             
npc_score_ok:
    call rendergamestats     
    
    cmp npcdir[esi], 0
    je reset_npc_right
    mov al, byte ptr [col]
    sub al, 2
    mov npcx[esi], al
    jmp drawnpc
reset_npc_right:
    mov npcx[esi], 1
    jmp drawnpc

drawnpc:
    movzx eax, npcy[esi]
    mul col
    movzx ebx, npcx[esi]
    add eax, ebx
    mov edi, eax
    mov grid[edi], 'N' 

    mov dh, npcy[esi]
    mov dl, npcx[esi]
    call gotoxy
    mov eax, lightred + (white * 16) 
    call settextcolor
    mov al, block
    call writechar

    pop esi
    pop ecx
    inc esi
    dec ecx
    cmp ecx, 0
    jg npcloop

skipnpcupdate:
    ret
updatenpcs endp

savescoretofile proc
    mov edx, offset filename
    call openinputfile
    cmp eax, invalid_handle_value
    je newfile
    mov filehandle, eax
    mov edx, offset filebuffer
    mov ecx, 4900 
    call readfromfile
    mov buffersize, eax
    mov eax, filehandle
    call closefile
    jmp appenddata
newfile:
    mov buffersize, 0 
appenddata:
    mov edi, offset filebuffer
    add edi, buffersize
    mov esi, offset playername
copyname:
    mov al, [esi]
    cmp al, 0
    je donename
    mov [edi], al
    inc esi
    inc edi
    jmp copyname
donename:
    mov esi, offset strsep
copysep:
    mov al, [esi]
    cmp al, 0
    je donesep
    mov [edi], al
    inc esi
    inc edi
    jmp copysep
donesep:
    mov eax, score
    call inttostring 
    mov esi, offset numbuffer
copyscore:
    mov al, [esi]
    cmp al, 0
    je donescore
    mov [edi], al
    inc esi
    inc edi
    jmp copyscore
donescore:
    mov esi, offset strnewline
copynl:
    mov al, [esi]
    cmp al, 0
    je donenl
    mov [edi], al
    inc esi
    inc edi
    jmp copynl
donenl:
    mov edx, offset filename
    call createoutputfile 
    mov filehandle, eax
    mov eax, edi
    sub eax, offset filebuffer
    mov ecx, eax 
    mov edx, offset filebuffer
    mov eax, filehandle
    call writetofile
    mov eax, filehandle
    call closefile
    ret
savescoretofile endp

inttostring proc
    pushad
    mov edi, offset numbuffer
    add edi, 15
    mov byte ptr [edi], 0 
    dec edi
    mov ebx, 10
convertloop:
    xor edx, edx
    div ebx 
    add dl, '0'
    mov [edi], dl
    dec edi
    test eax, eax
    jnz convertloop
    inc edi
    mov esi, edi
    mov edi, offset numbuffer
shiftloop:
    mov al, [esi]
    mov [edi], al
    inc esi
    inc edi
    cmp al, 0
    jne shiftloop
    popad
    ret
inttostring endp

renderhighscores proc
    mov eax, black + (white * 16)
    call settextcolor
    call clrscr
    call drawroad
    call drawmainpanel
    
    mov eax, green + (white * 16)
    call settextcolor
    mov dh, menu_title_row
    mov dl, menu_text_col+2
    call gotoxy
    mov edx, offset hstitle
    call writestring
    
    mov eax, black + (white * 16)
    call settextcolor
    
    mov edx, offset filename
    call openinputfile
    cmp eax, invalid_handle_value
    je nofile
    
    mov filehandle, eax
    mov edx, offset filebuffer
    mov ecx, 4900
    call readfromfile
    mov buffersize, eax
    
    mov edi, offset filebuffer
    add edi, eax
    mov byte ptr [edi], 0
    
    mov eax, filehandle
    call closefile

    mov esi, offset filebuffer   
    mov dh, menu_opt1_row        
    mov dl, menu_text_col        
    call gotoxy                  

printloop:
    mov al, [esi]                
    cmp al, 0                    
    je hsdone
    
    cmp al, 0dh                  
    je skipchar                  
    
    cmp al, 0ah                  
    je handlenewline
    
    call writechar               
    jmp nextchar

handlenewline:
    inc dh                       
    call gotoxy                  
    jmp nextchar

skipchar:
    
nextchar:
    inc esi
    jmp printloop

nofile:
    mov dh, menu_opt1_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset hsnoscores
    call writestring

hsdone:
    mov eax, yellow + (blue * 16)
    call settextcolor
    mov dh, 22 
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset footerback
    call writestring
    
    call readchar
    mov appstate, state_menu
    ret
renderhighscores endp

rendergameover proc
    mov eax, black + (white * 16)
    call settextcolor
    call clrscr
    call drawroad
    call drawmainpanel
    mov eax, red + (white * 16)
    call settextcolor
    mov dh, menu_title_row
    mov dl, menu_text_col+6
    call gotoxy
    mov edx, offset gameovertitle
    call writestring
    mov eax, black + (white * 16)
    call settextcolor
    mov dh, menu_opt2_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset txtfinalscore
    call writestring
    mov eax, score
    call writedec
    mov dh, menu_opt4_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset txtsaving
    call writestring
    call savescoretofile
    mov eax, yellow + (blue * 16)
    call settextcolor
    mov dh, menu_prompt_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset txtpresskey
    call writestring
    
    mov eax, 1000
    call delay    
flushkeys:
    call readkey  
    jnz flushkeys 
    
    call readchar 
    
    mov appstate, state_menu
    mov ingrid, 0 
    mov gameactive, 0 
    ret
rendergameover endp

rendervictory proc
    invoke Beep, 600, 100 
    invoke Beep, 800, 100 
    invoke Beep, 1000, 200 
    mov eax, black + (white * 16)
    call settextcolor
    call clrscr
    call drawroad
    call drawmainpanel
    mov eax, green + (white * 16)
    call settextcolor
    mov dh, menu_title_row
    mov dl, menu_text_col+2
    call gotoxy
    mov edx, offset victorytitle
    call writestring
    mov eax, blue + (white * 16)
    call settextcolor
    mov dh, menu_opt1_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset victorymsg
    call writestring
    mov eax, black + (white * 16)
    call settextcolor
    mov dh, menu_opt3_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset txtfinalscore
    call writestring
    mov eax, score
    call writedec
    mov dh, menu_opt4_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset txtsaving
    call writestring
    call savescoretofile
    mov eax, yellow + (blue * 16)
    call settextcolor
    mov dh, menu_prompt_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset txtpresskey
    call writestring
    
    mov eax, 1000
    call delay    
flushkeys_v:
    call readkey  
    jnz flushkeys_v 
    call readchar 
    
    mov appstate, state_menu
    mov ingrid, 0 
    mov gameactive, 0 
    ret
rendervictory endp

drawmainpanel proc
    mov eax, blue + (white * 16)
    call settextcolor
    mov dh, menu_top
    mov dl, menu_left
    call gotoxy
    mov al, box_tl
    call writechar
    mov ecx, menu_width-2
    mov al, box_h
dmp_top: call writechar
         loop dmp_top
    mov al, box_tr
    call writechar
    mov ecx, menu_height-2
    mov dh, menu_top+1
dmp_row: push ecx
         mov eax, blue + (white * 16)
         call settextcolor
         mov dl, menu_left
         call gotoxy
         mov al, box_v
         call writechar
         mov eax, white + (white * 16)
         call settextcolor
         mov dl, menu_left+1
         mov ecx, menu_width-2
dmp_inner: mov al, ' '
           call writechar
           loop dmp_inner
         mov eax, blue + (white * 16)
         call settextcolor
         mov al, box_v
         call writechar
         inc dh
         pop ecx
         loop dmp_row
    mov eax, blue + (white * 16)
    call settextcolor
    mov dh, menu_top+menu_height-1
    mov dl, menu_left
    call gotoxy
    mov al, box_bl
    call writechar
    mov ecx, menu_width-2
    mov al, box_h
dmp_bot: call writechar
         loop dmp_bot
    mov al, box_br
    call writechar
    ret
drawmainpanel endp

drawroad proc
    mov eax, gray + (black * 16)
    call settextcolor
    mov ecx, 80
    mov dh, 21
    mov dl, 0
    call gotoxy
    mov al, block
roadrow1loop: call writechar
              loop roadrow1loop
    mov ecx, 80
    mov dh, 22
    mov dl, 0
    call gotoxy
    mov al, block
roadrow2loop: call writechar
              loop roadrow2loop
    mov eax, yellow + (gray * 16)
    call settextcolor
    mov dh, 21
    mov dl, 2
    call gotoxy
    mov ecx, 19
roaddashloop: mov al, '-'
              call writechar
              mov al, ' '
              call writechar
              loop roaddashloop
    ret
drawroad endp

rendermainmenu proc
    mov eax, black + (white * 16)
    call settextcolor
    call clrscr
    call drawroad
    call drawmainpanel
    mov eax, red + (white * 16)
    call settextcolor
    mov dh, 2
    mov dl, 27
    call gotoxy
    mov edx, offset txttitlemain
    call writestring
    mov eax, gray + (white * 16)
    call settextcolor
    mov dh, 4
    mov dl, 23
    call gotoxy
    mov edx, offset txtsubtitle
    call writestring
    mov eax, magenta + (white * 16)
    call settextcolor
    mov dh, menu_title_row
    mov dl, menu_text_col+6
    call gotoxy
    mov edx, offset txtmenutitle
    call writestring
    mov eax, black + (white * 16)
    call settextcolor
    mov dh, menu_opt1_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset txtopt1
    call writestring
    mov dh, menu_opt2_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset txtopt2
    call writestring
    mov dh, menu_opt3_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset txtopt3
    call writestring
    mov dh, menu_opt4_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset txtopt4
    call writestring
    mov eax, blue + (white * 16)
    call settextcolor
    mov dh, menu_prompt_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset txtprompt
    call writestring
    call readchar
    mov inputchar, al
    cmp al, '1'
    je m_gomode
    cmp al, '2'
    je m_checkcont
    cmp al, '3'
    je m_hscore
    cmp al, '4'
    je m_exit
    ret
m_checkcont:
    cmp gameactive, 1
    jne m_contfail
    mov appstate, state_conti
    ret
m_contfail:
    mov eax, red + (white * 16)
    call settextcolor
    mov dh, menu_prompt_row
    mov dl, menu_text_col + 20
    call gotoxy
    mov edx, offset txterrcontinue
    call writestring
    mov eax, 500
    call delay
    ret
m_gomode: mov appstate, state_mode_select
          ret
m_hscore: mov appstate, state_highscore
          ret
m_exit: mov appstate, state_exit
        ret
rendermainmenu endp

rendermodeselect proc
    mov eax, black + (white * 16)
    call settextcolor
    call clrscr
    call drawroad
    call drawmainpanel
    mov eax, green + (white * 16)
    call settextcolor
    mov dh, menu_title_row
    mov dl, menu_text_col+4
    call gotoxy
    mov edx, offset modetitle
    call writestring
    mov eax, black + (white * 16)
    call settextcolor
    mov dh, menu_opt1_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset modeopt1
    call writestring
    mov dh, menu_opt2_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset modeopt2
    call writestring
    mov dh, menu_opt3_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset modeopt3
    call writestring
    mov dh, menu_opt4_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset modeopt4
    call writestring
    mov eax, blue + (white * 16)
    call settextcolor
    mov dh, menu_prompt_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset txtprompt
    call writestring
    call readchar
    cmp al, '1'
    je setcareer
    cmp al, '2'
    je settime
    cmp al, '3'
    je setendless
    cmp al, '4'
    je setback
    ret
setcareer: mov gamemode, 0
           mov appstate, state_level_select
           ret
settime: mov gamemode, 1
         mov appstate, state_level_select
         ret
setendless: mov gamemode, 2
            mov appstate, state_level_select
            ret
setback: mov appstate, state_menu
         ret
rendermodeselect endp

carselect proc
    mov eax, black + (white * 16)
    call settextcolor
    call clrscr
    call drawroad
    call drawmainpanel
    mov eax, green + (white * 16)
    call settextcolor
    mov dh, menu_title_row
    mov dl, menu_text_col+6
    call gotoxy
    mov edx, offset crtitle
    call writestring
    mov eax, black + (white * 16)
    call settextcolor
    mov dh, menu_opt1_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset cropt1
    call writestring
    mov dh, menu_opt2_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset cropt2
    call writestring
    mov dh, menu_opt3_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset cropt3
    call writestring
    mov dh, menu_opt4_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset cropt4
    call writestring
    mov eax, blue + (white * 16)
    call settextcolor
    mov dh, menu_prompt_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset crprompt
    call writestring
    call readchar
    mov inputchar, al
    cmp al, '1'
    je c1
    cmp al, '2'
    je c2
    cmp al, '3'
    je c3
    cmp al, '4'
    je cback
    ret
c1: mov carcolour, lightblue
    mov appstate, state_begun
    ret
c2: mov carcolour, yellow
    mov appstate, state_begun
    ret
c3: mov carcolour, gray
    mov appstate, state_begun
    ret
cback: mov appstate, state_menu
       ret
carselect endp

renderlevelselect proc
    mov eax, black + (white * 16)
    call settextcolor
    call clrscr
    call drawroad
    call drawmainpanel
    mov eax, green + (white * 16)
    call settextcolor
    mov dh, menu_title_row
    mov dl, menu_text_col+6
    call gotoxy
    mov edx, offset lvltitle
    call writestring
    mov eax, black + (white * 16)
    call settextcolor
    mov dh, menu_opt1_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset lvlopt1
    call writestring
    mov dh, menu_opt2_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset lvlopt2
    call writestring
    mov dh, menu_opt3_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset lvlopt3
    call writestring
    mov dh, menu_opt4_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset lvlopt4
    call writestring
    mov eax, blue + (white * 16)
    call settextcolor
    mov dh, menu_prompt_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset lvlprompt
    call writestring
    call readchar
    mov inputchar, al
    cmp al, '1'
    je l1
    cmp al, '2'
    je l2
    cmp al, '3'
    je l3
    cmp al, '4'
    je lback
    ret
l1: mov levelnumber,1
    call rendernameentry
    mov appstate,state_car_select
    ret
l2: mov levelnumber,2
    call rendernameentry
    mov appstate,state_car_select
    ret
l3: mov levelnumber,3
    call rendernameentry
    mov appstate,state_car_select
    ret
lback: mov appstate,state_menu
       ret
renderlevelselect endp

rendernameentry proc
    mov eax, black + (white * 16)
    call settextcolor
    call clrscr
    call drawroad
    call drawmainpanel
    mov eax, cyan + (white * 16)
    call settextcolor
    mov dh, menu_title_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset nametitle
    call writestring
    mov eax, black + (white * 16)
    call settextcolor
    mov dh, menu_opt1_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset nameinfo
    call writestring
    mov al, levelnumber
    add al,'0'
    call writechar
    call getplayername
    ret
rendernameentry endp

getplayername proc
nameloop:
    mov eax, black + (white * 16)
    call settextcolor
    mov dh, menu_opt2_row
    mov dl, menu_text_col
    call gotoxy
    mov ecx, menu_width-8
nameclr1: mov al,' '
          call writechar
          loop nameclr1
    mov dh, menu_opt3_row
    mov dl, menu_text_col
    call gotoxy
    mov ecx, menu_width-8
nameclr2: mov al,' '
          call writechar
          loop nameclr2
    mov dh, menu_opt2_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset txtentername
    call writestring
    mov edx, offset playername
    mov ecx, 30
    call readstring
    mov playernamelen, eax
    cmp eax, 0
    jne nameok
    mov eax, red + (white * 16)
    call settextcolor
    mov dh, menu_opt3_row
    mov dl, menu_text_col
    call gotoxy
    mov edx, offset txtnameerror
    call writestring
    jmp nameloop
nameok: ret
getplayername endp

updategamelogic proc
    cmp gamemode, 1
    jne skiptimer
    call getmseconds
    sub eax, starttime
    cmp eax, 60000 
    jle updatedisplay
    mov appstate, state_gameover
    ret
updatedisplay:
    pushad
    mov edx, 0
    mov ebx, 1000
    div ebx          
    mov ebx, 60
    sub ebx, eax     
    mov eax, black + (white * 16)
    call settextcolor
    mov dh, 11
    mov dl, 97       
    call gotoxy
    mov eax, ebx
    call writedec
    mov al, ' '      
    call writechar
    popad
skiptimer: ret
updategamelogic endp

rendergamestats proc
    pushad
    mov eax, black + (white * 16)
    call settextcolor
    mov dh, 1
    mov dl, 86
    call gotoxy
    mov edx, offset stattitle
    call writestring
    mov dh, 3
    mov dl, 86
    call gotoxy
    mov edx, offset statdriver
    call writestring
    mov edx, offset playername
    call writestring
    mov dh, 5
    mov dl, 86
    call gotoxy
    mov edx, offset statscore
    call writestring
    mov eax, score
    call writedec
    mov dh, 8
    mov dl, 86
    call gotoxy
    mov edx, offset statmodetitle
    call writestring
    mov dh, 9
    mov dl, 86
    call gotoxy
    movzx eax, gamemode
    cmp eax, 0
    je dispcareer
    cmp eax, 1
    je disptime
    cmp eax, 2
    je dispendless
    jmp modedone
dispcareer: mov edx, offset modeopt1+7 
            call writestring
            jmp modedone
disptime:   mov edx, offset modeopt2+7
            call writestring
            mov dh, 11
            mov dl, 86
            call gotoxy
            mov edx, offset stattime
            call writestring
            call getmseconds
            sub eax, starttime
            mov edx, 0
            mov ebx, 1000
            div ebx          
            mov ebx, 60
            sub ebx, eax     
            cmp ebx, 0
            jge printtime
            mov ebx, 0
            printtime:
            mov eax, ebx
            call writedec
            mov al, ' '
            call writechar
            jmp modedone
dispendless: mov edx, offset modeopt3+7
             call writestring
modedone: popad
          ret
rendergamestats endp

waitspace proc
    pushad 
    mov eax, blue + (white * 16) 
    call settextcolor
    mov dl, 86
    mov dh, 12
    call gotoxy
    cmp haspassenger, 1
    je showdropprompt
showpickprompt:
    mov edx, offset txtspaceprompt
    jmp printprompt
showdropprompt:
    mov edx, offset txtdropprompt
printprompt:
    call writestring
readinput:
    call readkey
    cmp al, 20h          
    je spacebarpressed
    jmp readinput        
spacebarpressed:
    cmp haspassenger, 1
    je dodropoff
dopickup:
    call pickpassenger
    jmp clearprompt
dodropoff:
    call droppassenger
clearprompt:
    mov eax, white + (white * 16) 
    call settextcolor
    mov ecx, 30          
    mov dh, 12
    mov dl, 86
clearloop:
    call gotoxy
    mov al, ' '
    call writechar
    inc dl 
    loop clearloop
    popad 
    ret 
waitspace endp

pickpassenger proc
    invoke Beep, 1500, 100 
    mov haspassenger, 1
    mov esi, targetindex
    mov grid[esi], '0' 
    pushad
    mov eax, esi
    xor edx, edx
    div col
    mov dh, al
    mov dl, dl
    call gotoxy
    mov eax, white + (white * 16)
    call settextcolor
    mov al, ' '      
    call writechar
    popad
    destination_loop:
    mov eax, 2436
    call randomrange
    
    push eax
    push edx
    mov ecx, 84
    xor edx, edx
    div ecx 
    cmp eax, 6
    je badrow1
    cmp eax, 12
    je badrow1
    cmp eax, 18
    je badrow1
    cmp eax, 24
    je badrow1
    pop edx
    pop eax
    
    cmp grid[eax*1], '0'
    jne destination_loop
    mov ecx, eax
    xor edx, edx
    div col
    mov dh, al           
    mov dl, dl           
    call gotoxy
    mov eax, lightgreen + (white * 16)
    call settextcolor
    mov al, '|'
    call writechar
    mov esi, ecx
    mov grid[esi], '|'
    ret
badrow1:
    pop edx
    pop eax
    jmp destination_loop
pickpassenger endp

droppassenger proc
    invoke Beep, 1000, 100 
    invoke Beep, 2000, 150 
    mov haspassenger, 0
    add score, 500
    inc passengersdelivered
    
    test passengersdelivered, 1 
    jnz skipspeedup             
    mov eax, npcmovedelay
    sub eax, 30
    cmp eax, minnpcdelay
    jge updatespeed
    mov eax, minnpcdelay
updatespeed:
    mov npcmovedelay, eax
skipspeedup:

    call rendergamestats
    mov esi, targetindex
    mov grid[esi], '0'
    pushad
    mov eax, esi
    xor edx, edx
    div col
    mov dh, al
    mov dl, dl
    call gotoxy
    mov eax, white + (white * 16)
    call settextcolor
    mov al, ' '      
    call writechar
    popad
    
    cmp gamemode, 0      
    jne spawnnew         
    cmp passengersdelivered, 5
    je setvictory        
    jmp spawnnew

setvictory:
    mov appstate, state_victory
    ret

spawnnew:
    new_passenger_loop:
    mov eax, 2436
    call randomrange
    
    push eax
    push edx
    mov ecx, 84
    xor edx, edx
    div ecx 
    cmp eax, 6
    je badrow2
    cmp eax, 12
    je badrow2
    cmp eax, 18
    je badrow2
    cmp eax, 24
    je badrow2
    pop edx
    pop eax
    
    cmp grid[eax*1], '0'
    jne new_passenger_loop
    mov ecx, eax
    xor edx, edx
    div col
    mov dh, al
    mov dl, dl
    call gotoxy
    mov eax, magenta + (white * 16)
    call settextcolor
    mov al, 'p'
    call writechar
    mov esi, ecx
    mov grid[esi], 'p'
    ret
badrow2:
    pop edx
    pop eax
    jmp new_passenger_loop
droppassenger endp

creategrid proc
    cmp ingrid, 1
    je redrawonly
    mov score, 0
    mov passengersdelivered, 0
    mov npcmovedelay, 150 
    call getmseconds
    mov starttime, eax
    mov eax, white + (white * 16)
    call settextcolor
    call clrscr
    
    mov ecx, 320
    gen_walls:
        mov eax, 2434
        call randomrange
        mov esi, eax
        mov grid[esi*1], '*'
    loop gen_walls

    mov ecx, 84 
    mov edi, 0
clearlaneloop:
    push ecx
    mov eax, 6
    mul col
    add eax, edi
    mov grid[eax], '0'
    mov eax, 12
    mul col
    add eax, edi
    mov grid[eax], '0'
    mov eax, 18
    mul col
    add eax, edi
    mov grid[eax], '0'
    mov eax, 24
    mul col
    add eax, edi
    mov grid[eax], '0'
    inc edi
    pop ecx
    loop clearlaneloop
    
    mov ecx, 5
    gen_pass:
    retry_pass:
        mov eax, 2434
        call randomrange
        
        push eax
        push edx
        mov ebx, 84
        xor edx, edx
        div ebx
        cmp eax, 6
        je bad_pass
        cmp eax, 12
        je bad_pass
        cmp eax, 18
        je bad_pass
        cmp eax, 24
        je bad_pass
        pop edx
        pop eax
        
        mov esi, eax
        mov grid[esi*1], 'p'
        loop gen_pass
        jmp done_pass
    bad_pass:
        pop edx
        pop eax
        jmp retry_pass
    done_pass:
    
    mov ecx, 10 
    gen_bonus:
    retry_bonus:
        mov eax, 2434
        call randomrange
        
        push eax
        push edx
        mov ebx, 84
        xor edx, edx
        div ebx
        cmp eax, 6
        je bad_bonus
        cmp eax, 12
        je bad_bonus
        cmp eax, 18
        je bad_bonus
        cmp eax, 24
        je bad_bonus
        pop edx
        pop eax
        
        mov esi, eax
        mov grid[esi*1], '$'
        loop gen_bonus
        jmp done_bonus
    bad_bonus:
        pop edx
        pop eax
        jmp retry_bonus
    done_bonus:
    
    movzx eax, cary          
    mov ebx, col            
    mul ebx                 
    movzx ecx, carx          
    add eax, ecx            
    mov esi, eax            
    mov grid[esi], 'c'
    mov ingrid, 1 
    mov gameactive, 1 
redrawonly:
    call drawfullgrid
    call rendergamestats
    ret
creategrid endp

drawfullgrid proc
    mov eax, white + (white * 16)
    call settextcolor
    call clrscr
    mov esi, 0       
    mov ecx, row     
    mov dh, -1       
    mov dl, -1       
    call gotoxy
    drawloopouter:
        inc dh
        push ecx
        mov ecx, col 
        drawloopinner:
            inc dl
            call gotoxy
            mov al, grid[esi]
            cmp al, '0'
            je drawroadtile
            cmp al, '*'
            je drawwalltile
            cmp al, 'p'
            je drawpasstile
            cmp al, '|'
            je drawdesttile
            cmp al, '$'
            je drawbonustile 
            cmp al, 'c'
            je drawcartile
            cmp al, 'n'  
            je drawnpctile
            jmp drawroadtile
            drawroadtile:
                mov eax, white + (white * 16)
                call settextcolor
                mov al, ' '
                call writechar
                jmp nexttile
            drawwalltile:
                mov eax, black + (black * 16)
                call settextcolor
                mov al, ' '
                call writechar
                jmp nexttile
            drawpasstile:
                mov eax, magenta + (white * 16)
                call settextcolor
                mov al, 'p'
                call writechar
                jmp nexttile
            drawdesttile:
                mov eax, lightgreen + (white * 16)
                call settextcolor
                mov al, '|'
                call writechar
                jmp nexttile
            drawbonustile: 
                mov eax, brown + (white * 16) 
                call settextcolor
                mov al, '$'
                call writechar
                jmp nexttile
            drawnpctile:  
                mov eax, lightred + (white * 16)
                call settextcolor
                mov al, block
                call writechar
                jmp nexttile
            drawcartile:
                movzx eax, carcolour
                shl eax, 4           
                movzx ebx, carcolour
                add eax, ebx         
                call settextcolor
                mov al, 'c'          
                call writechar
                jmp nexttile
            nexttile:
                inc esi
                dec ecx
                cmp ecx, 0
                jne drawloopinner
        pop ecx
        mov dl, -1
        dec ecx
        cmp ecx, 0
        jne drawloopouter
    ret
drawfullgrid endp

drawplyrcar proc
    ret
drawplyrcar endp

collectbonus proc
    invoke Beep, 2000, 50 
    add score, 100
    call rendergamestats
    ret
collectbonus endp

movecar proc
    call readkey
    jz nokey        
    cmp ah, 48h 
    je moveup
    cmp ah, 50h 
    je movedown
    cmp ah, 4bh 
    je moveleft
    cmp ah, 4dh 
    je moveright
    cmp al, 'p' 
    je m_exitmenu 
    cmp al, 'p'
    je m_exitmenu
    jmp endinput
nokey:
    jmp endinput
m_exitmenu:
    mov appstate, state_menu
    jmp endinput
moveup:
    cmp cary, 0
    jle endinput        
    movzx eax, cary
    dec eax             
    mul col             
    movzx ecx, carx
    add eax, ecx        
    mov edi, eax        
    cmp grid[edi], '*'
    je hitbarrier
    cmp grid[edi], 'p'
    je hitbarrier
    cmp grid[edi], '|'
    je hitbarrier
    cmp grid[edi], 'n' 
    je npchit
    cmp grid[edi], '$'
    jne domove_up
    call collectbonus
    jmp domove_up

domove_up:
    call erasecar        
    dec cary             
    call drawcarupdate   
    call checksurroundings 
    jmp endinput

movedown:
    mov al, byte ptr [row]
    dec al              
    cmp cary, al
    jge endinput        
    movzx eax, cary
    inc eax             
    mul col
    movzx ecx, carx
    add eax, ecx
    mov edi, eax        
    cmp grid[edi], '*'
    je hitbarrier
    cmp grid[edi], 'p'
    je hitbarrier
    cmp grid[edi], '|'
    je hitbarrier
    cmp grid[edi], 'n' 
    je npchit
    cmp grid[edi], '$'
    jne domove_down
    call collectbonus
    jmp domove_down

domove_down:
    call erasecar
    inc cary             
    call drawcarupdate
    call checksurroundings 
    jmp endinput

moveleft:
    cmp carx, 0
    jle endinput        
    movzx eax, cary
    mul col
    movzx ecx, carx
    dec ecx             
    add eax, ecx
    mov edi, eax        
    cmp grid[edi], '*'
    je hitbarrier
    cmp grid[edi], 'p'
    je hitbarrier
    cmp grid[edi], '|'
    je hitbarrier
    cmp grid[edi], 'n' 
    je npchit
    cmp grid[edi], '$'
    jne domove_left
    call collectbonus
    jmp domove_left

domove_left:
    call erasecar
    dec carx             
    call drawcarupdate
    call checksurroundings 
    jmp endinput

moveright:
    mov al, byte ptr [col]
    dec al              
    cmp carx, al
    jge endinput        
    movzx eax, cary
    mul col
    movzx ecx, carx
    inc ecx             
    add eax, ecx
    mov edi, eax        
    cmp grid[edi], '*'
    je hitbarrier
    cmp grid[edi], 'p'
    je hitbarrier
    cmp grid[edi], '|'
    je hitbarrier
    cmp grid[edi], 'n' 
    je npchit
    cmp grid[edi], '$'
    jne domove_right
    call collectbonus
    jmp domove_right

domove_right:
    call erasecar
    inc carx             
    call drawcarupdate
    call checksurroundings 
    jmp endinput

npchit:
    invoke Beep, 400, 100
    sub score, 5
    jns car_score_pos
    mov score, 0
car_score_pos:
    call rendergamestats
    ret

hitbarrier:
    cmp score, 10
    jl setzero
    sub score, 10
    jmp checkdeath
setzero:
    mov score, 0
checkdeath:
    call rendergamestats
    cmp score, 0
    jne endinput
    mov appstate, state_gameover
    jmp endinput
endinput:
    ret
movecar endp

checksurroundings proc
    pushad
    cmp cary, 0
    jle checkdown
    movzx eax, cary
    dec eax
    mul col
    movzx ecx, carx
    add eax, ecx
    mov esi, eax        
    call checkcellcontent
    cmp eax, 1          
    je donecheck
checkdown:
    mov al, byte ptr [row]
    dec al
    cmp cary, al
    jge checkleft
    movzx eax, cary
    inc eax
    mul col
    movzx ecx, carx
    add eax, ecx
    mov esi, eax        
    call checkcellcontent
    cmp eax, 1
    je donecheck
checkleft:
    cmp carx, 0
    jle checkright
    movzx eax, cary
    mul col
    movzx ecx, carx
    dec ecx
    add eax, ecx
    mov esi, eax        
    call checkcellcontent
    cmp eax, 1
    je donecheck
checkright:
    mov al, byte ptr [col]
    dec al
    cmp carx, al
    jge donecheck
    movzx eax, cary
    mul col
    movzx ecx, carx
    inc ecx
    add eax, ecx
    mov esi, eax        
    call checkcellcontent
donecheck:
    popad
    ret
checksurroundings endp

checkcellcontent proc
    cmp grid[esi], 'p'
    jne trydest
    cmp haspassenger, 1
    je nointeraction     
    mov targetindex, esi 
    call waitspace
    mov eax, 1            
    ret
trydest:
    cmp grid[esi], '|'
    jne nointeraction
    cmp haspassenger, 0
    je nointeraction     
    mov targetindex, esi 
    call waitspace
    mov eax, 1            
    ret
nointeraction:
    mov eax, 0
    ret
checkcellcontent endp

erasecar proc
    pushad
    movzx eax, cary
    mul col
    movzx ecx, carx
    add eax, ecx
    mov esi, eax        
    mov grid[esi], '0'  
    mov dl, carx
    mov dh, cary
    call gotoxy
    mov eax, white + (white * 16)
    call settextcolor
    mov al, ' '          
    call writechar
    popad
    ret
erasecar endp

drawcarupdate proc
    pushad
    movzx eax, cary
    mul col
    movzx ecx, carx
    add eax, ecx
    mov esi, eax        
    mov grid[esi], 'c'  
    mov dl, carx
    mov dh, cary
    call gotoxy
    movzx eax, carcolour
    shl eax, 4           
    movzx ebx, carcolour
    add eax, ebx         
    call settextcolor
    mov al, 'c'
    call writechar
    popad
    ret
drawcarupdate endp

end main