#!/bin/bash
##Name of Job
#SBATCH --job-name=genotype
##maximum run time, can be left out since there is no time limit defined on the cluster
##SBATCH --time=1:00:00
##number of servers used
#SBATCH --nodes=1
##number of cpus used on each server
#SBATCH --cpus-per-task=8
##amount of mem per cpu
##SBATCH --mem-per-cpu=2G
##Which partition standard, all, gpu or bigmem
#SBATCH --partition=all
##direct job to specific node in partition
##SBATCH -w=default-7
##Array
#SBATCH --array=1-22
##Where to write the log file and how to call it
## %j jobnumber %x name, %a for array
#SBATCH -o ../logs/genotype/%x_%j_%a.log

BASED=/mnt/work_data/max/umr
WD=${BASED}/vcf
SEEDFILE=${BASED}/chromosomes.list
SEED=$(awk "NR==$SLURM_ARRAY_TASK_ID" $SEEDFILE)
REF=${BASED}/ref/PN40024.v4.REF.fasta

echo "***Loading gatk and samtools***"
source ~/miniconda3/etc/profile.d/conda.sh
conda activate /mnt/tools/gatk

cd ${WD}

gatk --java-options "-Xmx24g -Xms4g" GenotypeGVCFs \
    -R  ${REF} \
    -V gendb://${BASED}/snpdb/${SEED} \
    -O ${WD}/${SEED}.vcf.gz
