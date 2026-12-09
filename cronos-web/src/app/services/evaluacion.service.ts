import { Injectable } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable } from 'rxjs';
import { Evaluacion, SeguimientoAprendiz } from '../models/evaluacion.model';

@Injectable({ providedIn: 'root' })
export class EvaluacionService {
  private apiUrl = 'https://cronos-api-snk9.onrender.com/api/Evaluacion';

  constructor(private http: HttpClient) {}

  insertarEvaluacion(evaluacion: Evaluacion): Observable<any> {
    return this.http.post<any>(`${this.apiUrl}/insertar`, evaluacion);
  }


  obtenerSeguimientoAprendices(): Observable<SeguimientoAprendiz[]> {
    return this.http.get<SeguimientoAprendiz[]>(`${this.apiUrl}/seguimiento`);
  }
}