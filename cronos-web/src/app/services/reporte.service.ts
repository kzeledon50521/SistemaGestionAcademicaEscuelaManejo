import { Injectable } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable } from 'rxjs';
import { ReporteFiltros, ReporteResultado } from '../models/reporte.model';
@Injectable({ providedIn: 'root' })
export class ReporteService {
  private readonly apiUrl = 'https://cronos-api-snk9.onrender.com/api/Reporte';
  constructor(private http: HttpClient) {}
  consultar(f: ReporteFiltros): Observable<ReporteResultado[]> {
    let params = new HttpParams().set('tipo', f.tipo);
    if (f.idCursoPaquete) params = params.set('idCursoPaquete', f.idCursoPaquete);
    if (f.idInstructor) params = params.set('idInstructor', f.idInstructor);
    if (f.fechaInicio) params = params.set('fechaInicio', f.fechaInicio);
    if (f.fechaFin) params = params.set('fechaFin', f.fechaFin);
    return this.http.get<ReporteResultado[]>(this.apiUrl, { params });
  }
}

