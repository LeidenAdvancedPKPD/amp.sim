#------------------------------------------ nmlistblock ------------------------------------------
#' convert a block to a list
#'
#' This function will convert a NONMEM block to a list including the type and separate formula parts
#'
#' @param dollmodel list with each item being a separate dollar block, usually obtain from \code{\link{get_nmblock}}
#'
#' @export
#' @return a list with the structured code
#' @author Richard Hooijmaijers
#' @examples
#'
#' nmmod <- system.file("example_models","PK.1CMT.ORAL.mod", package = "amp.sim")
#' lst   <- get_nmblock(nmmod, block = "PROB")
#' nmlistblock(lst)
#' 
nmlistblock <- function(dollmodel){
  finret <- lapply(1:length(dollmodel),function(blck){
    if(length(dollmodel[[blck]])==0){
      ret <- list(list(orig="",type="",LHS="",RHS="",comm="",cntrl="",dupl=FALSE))
    }else if(names(dollmodel)[blck]=="EST"){
      ret <- list(list(orig=paste(dollmodel[[blck]],collapse=" "),type="",LHS="",RHS="",comm="",cntrl="",dupl=FALSE))
    }else{
      ret  <- lapply(dollmodel[[blck]],function(x){
        type <- ""
        xnc  <- trimws(sub(";.*","",x)) # strip comments for accurate obtaining type of line
        if(grepl("=",xnc)) type <- "formula"
        if(grepl("A_0\\([[:digit:]]*\\)",xnc)) type <- "init"
        if(grepl("(^|[^[:alnum:]_])(IF|ELSE[[:blank:]]*IF|ELSEIF)[[:blank:]]*\\(|(^|[^[:alnum:]_])(ENDIF|END[[:blank:]]*IF|ELSE)$",xnc,ignore.case=TRUE)) type <- "controlflow"
        #if(grepl("IF\\(|IF[[:blank:]]*\\(",xnc) & grepl("=",xnc)) type <- "control+formula"
        if(grepl("^IF[[:blank:]]*\\(",xnc,ignore.case=TRUE) & grepl("(?<![=<>!/])=(?![=])",xnc, perl=TRUE)) type <- "control+formula"
        # Take into account verbatim starting with " handle is at a comment for now
        if(grepl("^;",trimws(x)))  type <- "comment"
        if(grepl("^\"",trimws(x))) type <- "comment"
        if(trimws(x)=="")  type <- "empty"
        comm  <- strsplit(x,";")[[1]]
        comm  <- ifelse(length(comm)>1,paste(comm[2:length(comm)],collapse=";"),"")
        if(grepl("^\"",trimws(x))) comm <- paste(x, "-- verbatim code commented by amp.sim")
        cntrl <- ""
        if(type=="controlflow")     cntrl <- trimws(gsub(";.*","",x))
        if(type=="control+formula"){
          clbr  <- pos_clpar(xnc) 
          cntrl <- substr(xnc,1,clbr)
          #cntrl <- gsub("=.*","",xnc)
          #cntrl <- sub("\\)([^\\)]*)$",")",cntrl)
        }
        if(type%in%c("formula","control+formula","init")){
          if(type=="control+formula") xnc <- trimws(substring(xnc,clbr+1))
          LHS   <- gsub("=.*","",xnc)
          #LHS   <- gsub("IF.*\\(.*\\)","",LHS)
          LHS   <- trimws(LHS)
          RHS   <- sub(".*?=","",xnc)
          RHS   <- gsub("ERR(\\([[:digit:]]*\\))","EPS\\1",RHS) # Make sure residual is always coded as EPS
        }else{
          LHS <- RHS <- ""
        }
        if(type=="") type <- "comment"
        return(list(orig=x,type=type,LHS=LHS,RHS=RHS,comm=comm,cntrl=cntrl,dupl=FALSE))
      })
      retd <- duplicated(sapply(ret,"[[","LHS"))
      ret <- lapply(1:length(ret), function(x){
        cur      <- ret[[x]]
        cur$dupl <- retd[x]
        cur
      })
    }
    return(ret)
  })
  names(finret) <- names(dollmodel)
  return(finret)
}
