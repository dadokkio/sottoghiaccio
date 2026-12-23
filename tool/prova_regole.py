#!/usr/bin/env python3
"""Prova le regole del database sull'emulatore locale di Firebase.

Simula, via REST, ogni passaggio di lib/online.dart (stanze, partita veloce,
partita, uscita, classifiche) e una serie di abusi che devono essere rifiutati.

    firebase emulators:exec --only auth,database --project sottoghiaccio "python3 tool/prova_regole.py"

Non tocca il database vero: parla solo con gli emulatori (accesso su 9099, database su 9000).
Ogni nome (anna, bea…) diventa un utente anonimo con un gettone vero, come nell'app.
"""
import re
import json
import sys
import urllib.error
import urllib.request

BASE = 'http://127.0.0.1:9000'
NS = 'sottoghiaccio-default-rtdb'
NOW = {'.sv': 'timestamp'}


AUTH = 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=prova'
NAMES = ['anna', 'bea', 'carla', 'dora', 'eva']
USERS = {}  # nome -> (uid, gettone)


def login(name):
    """Accesso anonimo sull'emulatore, come signInAnonymously() nell'app."""
    if name not in USERS:
        req = urllib.request.Request(AUTH, data=b'{"returnSecureToken": true}', method='POST')
        req.add_header('Content-Type', 'application/json')
        with urllib.request.urlopen(req) as r:
            v = json.loads(r.read())
        USERS[name] = (v['localId'], v['idToken'])
    return USERS[name]


def real(text):
    """Sostituisce i nomi (anna, bea…) con gli uid veri, nei percorsi e nei dati."""
    return re.sub(r'\b(' + '|'.join(NAMES) + r')\b', lambda m: login(m.group(1))[0], text)


def call(method, path, user=None, body=None):
    url = f'{BASE}/{real(path)}.json?ns={NS}'
    if user:
        url += '&auth=' + login(user)[1]
    data = None if body is None else real(json.dumps(body)).encode()
    req = urllib.request.Request(url, data=data, method=method)
    try:
        with urllib.request.urlopen(req) as r:
            return True, json.loads(r.read() or 'null')
    except urllib.error.HTTPError as e:
        return False, e.read().decode()


failures = 0


def expect(ok, what, method, path, uid, body=None):
    global failures
    got, res = call(method, path, uid, body)
    mark = 'ok ' if got == ok else 'NO '
    if got != ok:
        failures += 1
    verb = 'permesso' if ok else 'rifiutato'
    print(f'{mark} {verb:9} {what}' + ('' if got == ok else f'  -> {res}'))
    return res


def room(host, guest=None):
    r = {'host': host, 'hostName': host.capitalize(), 'seed': 123, 'level': 5, 'at': NOW}
    if guest:
        r.update(guest=guest, guestName=guest.capitalize())
    return r


ok, no = True, False

print('— Stanza con codice')
expect(ok, 'anna crea la stanza ABCDE', 'PUT', 'rooms/ABCDE', 'anna', room('anna'))
expect(no, 'senza accesso non si legge', 'GET', 'rooms/ABCDE', None)
expect(ok, 'bea legge la stanza', 'GET', 'rooms/ABCDE', 'bea')
expect(no, 'anna entra nella propria stanza', 'PATCH', 'rooms/ABCDE', 'anna',
       {'guest': 'anna', 'guestName': 'Anna'})
expect(no, 'bea entra a nome di carla', 'PATCH', 'rooms/ABCDE', 'bea',
       {'guest': 'carla', 'guestName': 'Carla'})
expect(ok, 'bea entra', 'PATCH', 'rooms/ABCDE', 'bea', {'guest': 'bea', 'guestName': 'Bea'})
expect(ok, 'bea rientra (stesso ospite)', 'PATCH', 'rooms/ABCDE', 'bea',
       {'guest': 'bea', 'guestName': 'Bea'})
expect(no, 'carla entra nella stanza piena', 'PATCH', 'rooms/ABCDE', 'carla',
       {'guest': 'carla', 'guestName': 'Carla'})
expect(no, 'carla cambia il nome dell\'ospite', 'PUT', 'rooms/ABCDE/guestName', 'carla', 'Pippo')
expect(ok, 'anna è pronta', 'PUT', 'rooms/ABCDE/ready/anna', 'anna', True)
expect(ok, 'bea è pronta', 'PUT', 'rooms/ABCDE/ready/bea', 'bea', True)
expect(ok, 'anna prepara l\'uscita (onDisconnect)', 'PUT', 'rooms/ABCDE/left/anna', 'anna', False)

print('— Partita')
state = '0' * 120 + '|3.0.3.0|1.4.1|0|0|100'
expect(ok, 'anna manda il suo campo', 'PUT', 'rooms/ABCDE/state/anna', 'anna', state)
expect(ok, 'bea manda il suo campo', 'PUT', 'rooms/ABCDE/state/bea', 'bea', state)
expect(ok, 'anna manda 2 righe', 'POST', 'rooms/ABCDE/hits/anna', 'anna', 2)
expect(ok, 'bea manda 4 righe', 'POST', 'rooms/ABCDE/hits/bea', 'bea', 4)
expect(no, 'bea scrive il campo di anna', 'PUT', 'rooms/ABCDE/state/anna', 'bea', state)
expect(no, 'bea manda righe a nome di anna', 'POST', 'rooms/ABCDE/hits/anna', 'bea', 4)
expect(no, 'carla (estranea) scrive il proprio campo', 'PUT', 'rooms/ABCDE/state/carla', 'carla', state)
expect(no, 'carla si dichiara pronta', 'PUT', 'rooms/ABCDE/ready/carla', 'carla', True)
expect(no, 'anna manda 50 righe', 'POST', 'rooms/ABCDE/hits/anna', 'anna', 50)
expect(no, 'anna manda un campo enorme', 'PUT', 'rooms/ABCDE/state/anna', 'anna', 'x' * 1000)
expect(no, 'carla cancella la stanza', 'DELETE', 'rooms/ABCDE', 'carla')
expect(no, 'carla sovrascrive la stanza', 'PUT', 'rooms/ABCDE', 'carla', room('carla'))
expect(no, 'bea si prende la stanza (host)', 'PUT', 'rooms/ABCDE/host', 'bea', 'bea')
expect(no, 'anna aggiunge un campo strano', 'PUT', 'rooms/ABCDE/chat', 'anna', 'ciao')

print('— Uscita')
expect(ok, 'anna esce', 'PUT', 'rooms/ABCDE/left/anna', 'anna', True)
expect(ok, 'bea esce', 'PUT', 'rooms/ABCDE/left/bea', 'bea', True)
expect(ok, 'bea (ospite) cancella la stanza', 'DELETE', 'rooms/ABCDE', 'bea')
expect(no, 'uscita in ritardo in stanza cancellata', 'PUT', 'rooms/ABCDE/left/anna', 'anna', True)
expect(ok, 'anna crea un\'altra stanza', 'PUT', 'rooms/FGHJK', 'anna', room('anna'))
expect(ok, 'anna (host) la cancella', 'DELETE', 'rooms/FGHJK', 'anna')

print('— Creazione')
expect(no, 'stanza con host diverso da sé', 'PUT', 'rooms/LMNPQ', 'carla', room('anna'))
expect(no, 'codice non valido', 'PUT', 'rooms/abc', 'anna', room('anna'))
expect(no, 'stanza senza seme', 'PUT', 'rooms/LMNPQ', 'anna',
       {'host': 'anna', 'hostName': 'Anna', 'level': 5, 'at': NOW})
expect(no, 'nome troppo lungo', 'PUT', 'rooms/LMNPQ', 'anna',
       {**room('anna'), 'hostName': 'x' * 30})

print('— Partita veloce')
expect(ok, 'carla si mette in coda', 'PUT', 'queue/carla', 'carla', {'name': 'Carla', 'at': NOW})
expect(ok, 'dora legge la coda', 'GET', 'queue', 'dora')
expect(no, 'dora mette in coda carla', 'PUT', 'queue/carla', 'dora', {'name': 'X', 'at': NOW})
expect(no, 'dora mette un orario finto', 'PUT', 'queue/dora', 'dora', {'name': 'Dora', 'at': 1})
expect(ok, 'dora toglie carla dalla coda', 'DELETE', 'queue/carla', 'dora')
expect(ok, 'dora crea la stanza con carla', 'PUT', 'rooms/RSTUV', 'dora', room('dora', 'carla'))
expect(no, 'eva manda a carla una stanza non sua', 'PUT', 'users/carla/room', 'eva', 'RSTUV')
expect(no, 'dora manda a eva la stanza di carla', 'PUT', 'users/eva/room', 'dora', 'RSTUV')
expect(no, 'dora manda a carla un codice inventato', 'PUT', 'users/carla/room', 'dora', 'WXYZ2')
expect(ok, 'dora manda a carla il codice', 'PUT', 'users/carla/room', 'dora', 'RSTUV')
expect(no, 'dora legge la casella di carla', 'GET', 'users/carla', 'dora')
expect(ok, 'carla legge il codice', 'GET', 'users/carla/room', 'carla')
expect(ok, 'carla svuota la casella', 'DELETE', 'users/carla/room', 'carla')
expect(ok, 'carla si toglie dalla coda', 'DELETE', 'queue/carla', 'carla')
expect(ok, 'carla è pronta', 'PUT', 'rooms/RSTUV/ready/carla', 'carla', True)
expect(ok, 'dora non risponde: la cancella', 'DELETE', 'rooms/RSTUV', 'dora')

print('— Classifiche')
day = {'name': 'Anna', 'score': 1970000, 'won': True, 'pieces': 30, 'seconds': 90,
       'depth': 100, 'at': NOW}
expect(ok, 'anna manda la sfida di oggi', 'PUT', 'daily/20261223/anna', 'anna', day)
expect(no, 'anna la rimanda migliore', 'PUT', 'daily/20261223/anna', 'anna',
       {**day, 'score': 1999000})
expect(ok, 'anna cambia nome', 'PUT', 'daily/20261223/anna/name', 'anna', 'Annina')
expect(no, 'bea cambia il nome di anna', 'PUT', 'daily/20261223/anna/name', 'bea', 'Pippo')
expect(ok, 'bea legge la classifica', 'GET', 'daily/20261223', 'bea')
expect(ok, 'anna esce dalla classifica', 'DELETE', 'daily/20261223/anna', 'anna')
expect(ok, 'anna manda la sfida di ieri', 'PUT', 'daily/20261222/anna', 'anna', day)
expect(no, 'bea cancella la sfida di anna', 'DELETE', 'daily/20261222/anna', 'bea')
expect(ok, 'anna toglie anche la sfida di ieri', 'DELETE', 'daily/20261222/anna', 'anna')
expect(no, 'giorno non valido', 'PUT', 'daily/ieri/anna', 'anna', day)
expect(ok, 'anna record discesa 4', 'PUT', 'descent/anna', 'anna',
       {'name': 'Anna', 'score': 4, 'depth': 4, 'at': NOW})
expect(no, 'anna record discesa più basso', 'PUT', 'descent/anna', 'anna',
       {'name': 'Anna', 'score': 3, 'depth': 3, 'at': NOW})
expect(ok, 'anna record discesa 6', 'PUT', 'descent/anna', 'anna',
       {'name': 'Anna', 'score': 6, 'depth': 6, 'at': NOW})
expect(no, 'bea scrive il record di anna', 'PUT', 'descent/anna', 'bea',
       {'name': 'Bea', 'score': 9, 'depth': 9, 'at': NOW})

print()
print('Tutto come previsto.' if failures == 0 else f'{failures} risultati inattesi.')
sys.exit(1 if failures else 0)
