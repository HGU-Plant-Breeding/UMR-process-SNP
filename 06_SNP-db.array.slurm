#!/bin/bash

##Name of Job
#SBATCH --job-name=snpdb

##maximum run time, can be left out since there is no time limit defined on the cluster
##SBATCH --time=1:00:00

##number of servers used
#SBATCH --nodes=1

##number of cpus used on each server
#SBATCH --cpus-per-task=12

##Which partition standard, default, gpu or bigmem
#SBATCH --partition=all

##direct job to specific node in partition
##SBATCH -w=default-7

##Array
#SBATCH --array=1-22

##Where to write the log file and how to call it
## %j jobnumber %x name, %a for array
#SBATCH -o ../logs/snpdb/%x_%j.log

WD=/mnt/work_data/max/umr
#bioawk -c fastx '{print $name}' PN40024.v4.REF.fasta > PN40024.v4.REF.intervalls
#for i in $(cat ./samples.list | cut -f1)
#do echo -e $i'\t'/mnt/work_data/max/umr/gatk/${i}_dedup_rg.gvcf.gz
#done > gatk/libs.list
SEEDFILE=${WD}/ref/PN40024.v4.REF.intervalls
CONTIG=$(awk "NR==$SLURM_ARRAY_TASK_ID" $SEEDFILE | cut -f 1)

echo "***Loading gatk***"
source ~/miniconda3/etc/profile.d/conda.sh
conda activate /mnt/tools/gatk

cd ${WD}/gatk
mkdir ../tmp

echo "***running GenomicsDBImport on ${CONTIG}***"

gatk --java-options "-Xmx40g -Xms40g" GenomicsDBImport \
--genomicsdb-workspace-path ${WD}/snpdb/${CONTIG} \
--sample-name-map ${WD}/gatk/libs.list --tmp-dir ${WD}/tmp \
--reader-threads 10 --genomicsdb-vcf-buffer-size 1000000 \
-L ${CONTIG}

echo exit_status $?
